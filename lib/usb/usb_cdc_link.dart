import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:Technoswitch/ble/ts_frame.dart';
import 'package:Technoswitch/usb/usb_com_port.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';

/// Windows CDC COM link at 115200 8N1 with no flow control.
///
/// DTR and RTS are driven explicitly. Open pulses them off, then on, so the
/// panel sees an edge. Close drops them before the port handle is released.
/// Bytes on the wire are Techno Switch frames. The reader waits for the
/// length at bytes 6–7, then checks that the frame ends with EOT.
class UsbCdcLink {
  SerialPort? _port;
  SerialPortReader? _reader;
  StreamSubscription<Uint8List>? _readerSub;
  final StreamController<Uint8List> _frames =
      StreamController<Uint8List>.broadcast();
  final _TsRxAssembler _assembler = _TsRxAssembler();

  UsbComPort? current;

  Stream<Uint8List> get frames => _frames.stream;

  bool get isOpen => _port?.isOpen ?? false;

  static List<UsbComPort> listPorts() {
    if (!Platform.isWindows) return const [];

    final listed = <UsbComPort>[];
    for (final name in SerialPort.availablePorts) {
      final port = SerialPort(name);
      try {
        final vendorId = _optionalInt(() => port.vendorId);
        listed.add(
          UsbComPort(
            name: name,
            productName: _optionalString(() => port.productName),
            manufacturer: _optionalString(() => port.manufacturer),
            serialNumber: _optionalString(() => port.serialNumber),
            description: _optionalString(() => port.description),
            vendorId: vendorId,
            productId: _optionalInt(() => port.productId),
            isUsbTransport:
                port.transport == SerialPortTransport.usb || vendorId != null,
          ),
        );
      } catch (_) {
      } finally {
        port.dispose();
      }
    }

    final usb = listed.where((port) => port.isUsbTransport).toList();
    return usb.isNotEmpty ? usb : listed;
  }

  static UsbComPort? findByName(String name) {
    for (final port in listPorts()) {
      if (port.name.toLowerCase() == name.toLowerCase()) return port;
    }
    return null;
  }

  Future<void> open(UsbComPort port) async {
    await close();
    debugPrint('USB device descriptors: ${port.descriptorSummary}');

    final serial = SerialPort(port.name);
    if (!serial.openReadWrite()) {
      final message = SerialPort.lastError?.message;
      serial.dispose();
      throw Exception(
        message == null || message.isEmpty
            ? 'Could not open ${port.name}'
            : message,
      );
    }

    // Windows often raises DTR as soon as the port opens. Pulse it so the
    // panel sees a real edge instead of a line that was already high.
    try {
      _applyLineState(serial, dtr: SerialPortDtr.off, rts: SerialPortRts.off);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      _applyLineState(serial, dtr: SerialPortDtr.on, rts: SerialPortRts.on);
    } catch (_) {
      try {
        serial.close();
      } catch (_) {}
      serial.dispose();
      rethrow;
    }

    _port = serial;
    current = port;
    final reader = SerialPortReader(serial, timeout: 200);
    _reader = reader;
    _readerSub = reader.stream.listen((data) {
      for (final frame in _assembler.add(data)) {
        if (!_frames.isClosed) _frames.add(frame);
      }
    }, onError: (Object error, StackTrace stack) {
      if (!_frames.isClosed) _frames.addError(error, stack);
    });
  }

  void write(Uint8List bytes) {
    final port = _port;
    if (port == null || !port.isOpen) {
      throw StateError('USB port is not open');
    }

    var offset = 0;
    while (offset < bytes.length) {
      final written = port.write(
        Uint8List.sublistView(bytes, offset),
        timeout: 1000,
      );
      if (written <= 0) {
        final message = SerialPort.lastError?.message;
        throw Exception(
          message == null || message.isEmpty ? 'USB write failed' : message,
        );
      }
      offset += written;
    }
  }

  Future<void> close() async {
    await _readerSub?.cancel();
    _readerSub = null;
    _reader?.close();
    _reader = null;
    _assembler.clear();
    current = null;

    final port = _port;
    _port = null;
    if (port == null) return;
    try {
      if (port.isOpen) {
        _applyLineState(port, dtr: SerialPortDtr.off, rts: SerialPortRts.off);
        port.close();
      }
    } catch (_) {}
    port.dispose();
  }

  /// The port keeps the config object. The next apply, or [SerialPort.dispose], frees it.
  void _applyLineState(SerialPort port, {required int dtr, required int rts}) {
    final config = SerialPortConfig();
    config.baudRate = 115200;
    config.bits = 8;
    config.parity = SerialPortParity.none;
    config.stopBits = 1;
    config.setFlowControl(SerialPortFlowControl.none);
    config.dtr = dtr;
    config.rts = rts;
    port.config = config;
  }

  static String? _optionalString(String? Function() read) {
    try {
      final value = read()?.trim();
      if (value == null || value.isEmpty) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  static int? _optionalInt(int? Function() read) {
    try {
      return read();
    } catch (_) {
      return null;
    }
  }
}

class _TsRxAssembler {
  final List<int> _bytes = <int>[];

  void clear() => _bytes.clear();

  List<Uint8List> add(List<int> chunk) {
    _bytes.addAll(chunk);
    final frames = <Uint8List>[];

    while (_bytes.isNotEmpty) {
      final sot = _bytes.indexOf(BleConstants.sot);
      if (sot < 0) {
        _bytes.clear();
        break;
      }
      if (sot > 0) _bytes.removeRange(0, sot);
      if (_bytes.length < TsFrame.dataLengthOffset + 2) break;

      final int wireLength = _bytes[TsFrame.dataLengthOffset] |
          (_bytes[TsFrame.dataLengthOffset + 1] << 8);
      final int? newFrameLength = _newFrameLength(wireLength);
      if (newFrameLength != null) {
        if (_bytes.length < newFrameLength) break;
        if (_bytes[newFrameLength - 1] == BleConstants.eot) {
          frames.add(Uint8List.fromList(_bytes.sublist(0, newFrameLength)));
          _bytes.removeRange(0, newFrameLength);
          continue;
        }
        _bytes.removeAt(0);
        continue;
      }

      if (_bytes.length < _legacyFrameLength) break;
      if (_bytes[_legacyFrameLength - 1] == BleConstants.eot) {
        frames.add(Uint8List.fromList(_bytes.sublist(0, _legacyFrameLength)));
        _bytes.removeRange(0, _legacyFrameLength);
        continue;
      }
      _bytes.removeAt(0);
    }

    return frames;
  }

  static const int _legacyFrameLength = 216;
  static const int _maxFrameLength = 8192;

  int? _newFrameLength(int wireLength) {
    if (wireLength < TsFrame.countedHeaderLength) return null;
    final int bodyLength = wireLength - TsFrame.countedHeaderLength;
    final int length = TsFrame.overhead + bodyLength;
    if (length > _maxFrameLength) return null;
    return length;
  }
}
