import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:win_ble/win_ble.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:Technoswitch/ble/ble_manager.dart';
import 'package:Technoswitch/config/ble/system_config_crc_store.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_msd_utils.dart';
import 'package:Technoswitch/utils/logger.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

class BluetoothService {
  final FlutterReactiveBle _ble = FlutterReactiveBle();

  StreamSubscription<DiscoveredDevice>? _scanSub;
  final List<DiscoveredDevice> _scanResults = [];
  final StreamController<List<DiscoveredDevice>> _resultsController =
      StreamController<List<DiscoveredDevice>>.broadcast();

  StreamSubscription<ConnectionStateUpdate>? _connectionSub;
  DiscoveredDevice? connectedDevice;
  final Set<String> _loggedScanCrc = <String>{};

  QualifiedCharacteristic? _readCharacteristic;
  QualifiedCharacteristic? _writeCharacteristic;

  Stream<List<DiscoveredDevice>> get scanResultsStream =>
      _resultsController.stream;

  final BleManager ble = Get.find<BleManager>();

  Future<void> requestPermissions() async {
    await Permission.bluetooth.request();
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.bluetoothAdvertise.request();
    await Permission.location.request();
  }

  Future<bool> ensurePoweredOn() async {
    final status = await _ble.statusStream.first;
    return status == BleStatus.ready;
  }

  /// Asks Windows to turn the Bluetooth radio on, then reads the radio state.
  /// The helper does not return a reliable state, so the read is the result.
  Future<bool> turnRadioOn() async {
    if (!Platform.isWindows) return false;
    try {
      await WinBle.updateBluetoothState(true);
    } catch (_) {}
    for (var attempt = 0; attempt < 8; attempt++) {
      try {
        if (await WinBle.getBluetoothState() == BleState.On) return true;
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }

  Future<void> startScanning({
    bool disconnectIfConnected = true,
    Duration postDisconnectDelay = const Duration(seconds: 2),
  }) async {
    if (disconnectIfConnected && ble.isConnected) {
      final deviceId = ble.connectedDeviceId.value;
      await ble.disconnectHandler(
        deviceId: deviceId.isNotEmpty ? deviceId : null,
      );
      await ble.shutdown(deviceId: deviceId.isNotEmpty ? deviceId : null);
      if (postDisconnectDelay > Duration.zero) {
        await Future.delayed(postDisconnectDelay);
      }
    }

    _scanResults.clear();

    await _scanSub?.cancel();

    _scanSub = _ble
        .scanForDevices(
          withServices: [BleConstants.primaryService],
          scanMode: ScanMode.lowLatency,
        )
        .listen(
          (device) {
            final index = _scanResults.indexWhere((d) => d.id == device.id);

            if (index == -1) {
              _scanResults.add(device);
              _logAdvertisedConfigCrc(device);
              _resultsController.add(List.unmodifiable(_scanResults));
              return;
            }

            final existing = _scanResults[index];
            final manufacturerChanged =
                !_listEquals(
                  existing.manufacturerData,
                  device.manufacturerData,
                );
            final nameChanged = existing.name != device.name;
            final rssiChanged = existing.rssi != device.rssi;

            if (manufacturerChanged || nameChanged || rssiChanged) {
              _scanResults[index] = device;
              if (manufacturerChanged) _logAdvertisedConfigCrc(device);
              _resultsController.add(List.unmodifiable(_scanResults));
            }
          },
          onError: (e) {
            debugPrint('Scan error: $e');
          },
        );
  }

  void _logAdvertisedConfigCrc(DiscoveredDevice device) {
    final advertised = BleMsdUtils.advertisedConfigCrc(device.manufacturerData);
    if (advertised == null) return;
    if (!_loggedScanCrc.add('${device.id}:$advertised')) return;
    unawaited(
      SystemConfigCrcStore.logScan(
        name: device.name,
        deviceId: device.id,
        manufacturerData: device.manufacturerData,
      ),
    );
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> stopScanning() async {
    await _scanSub?.cancel();
    _scanSub = null;
  }

  Future<void> connect(
    DiscoveredDevice device, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    await disconnect();

    final connectionStream = _ble.connectToDevice(
      id: device.id,
      connectionTimeout: const Duration(seconds: 8),
    );

    final Completer<void> connectedCompleter = Completer();
    connectedDevice = device;

    connectionStream.listen((update) {
      if (update.connectionState == DeviceConnectionState.connected) {
        _readCharacteristic = QualifiedCharacteristic(
          serviceId: BleConstants.primaryService,
          characteristicId: BleConstants.primaryReadChar,
          deviceId: device.id,
        );

        _writeCharacteristic = QualifiedCharacteristic(
          serviceId: BleConstants.primaryService,
          characteristicId: BleConstants.primaryWriteChar,
          deviceId: device.id,
        );

        connectedCompleter.complete();
      }

      if (update.connectionState == DeviceConnectionState.disconnected) {
        Logger(StringConstants.disconnected2);
      }
    });
    await _ble.requestMtu(deviceId: device.id, mtu: 247);
    await Future.delayed(const Duration(milliseconds: 200));
    await connectedCompleter.future;
  }

  Stream<List<int>>? get notifyStream {
    if (_readCharacteristic == null) return null;

    return _ble.subscribeToCharacteristic(_readCharacteristic!);
  }

  Future<void> write(List<int> data, {bool withoutResponse = true}) async {
    if (_writeCharacteristic == null) return;

    if (withoutResponse) {
      await _ble.writeCharacteristicWithoutResponse(
        _writeCharacteristic!,
        value: data,
      );
    } else {
      await _ble.writeCharacteristicWithResponse(
        _writeCharacteristic!,
        value: data,
      );
    }
  }

  Future<void> disconnect() async {
    await _connectionSub?.cancel();
    _connectionSub = null;

    connectedDevice = null;
    _readCharacteristic = null;
    _writeCharacteristic = null;
  }

  void dispose() {
    _scanSub?.cancel();
    _connectionSub?.cancel();
    _resultsController.close();
  }
}
