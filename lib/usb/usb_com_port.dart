import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

/// A Windows CDC COM port captured while it was enumerated.
class UsbComPort {
  const UsbComPort({
    required this.name,
    this.productName,
    this.manufacturer,
    this.serialNumber,
    this.description,
    this.vendorId,
    this.productId,
    this.isUsbTransport = false,
  });

  final String name;
  final String? productName;
  final String? manufacturer;
  final String? serialNumber;
  final String? description;
  final int? vendorId;
  final int? productId;
  final bool isUsbTransport;

  /// Panel id stored for this port. The `USB_` prefix marks the link type.
  String get panelId => '${StringConstants.usb}$name';

  String get label {
    final product = productName?.trim() ?? '';
    if (product.isNotEmpty) return product;
    final described = description?.trim() ?? '';
    if (described.isNotEmpty) return described;
    return name;
  }

  String get subtitle {
    final vid = _hex(vendorId);
    final pid = _hex(productId);
    return '$name   VID $vid   PID $pid';
  }

  String get descriptorSummary => [
    'port=$name',
    'vendorId=${_hex(vendorId)}',
    'productId=${_hex(productId)}',
    'manufacturer=${manufacturer ?? 'unavailable'}',
    'product=${productName ?? 'unavailable'}',
    'serialNumber=${serialNumber ?? 'unavailable'}',
    'description=${description ?? 'unavailable'}',
  ].join(', ');

  DiscoveredDevice toDiscoveredDevice() {
    return DiscoveredDevice(
      id: panelId,
      name: label,
      serviceData: const {},
      manufacturerData: const [],
      rssi: 0,
      serviceUuids: const [],
    );
  }

  static String? portNameFromPanelId(String panelId) {
    if (!panelId.startsWith(StringConstants.usb)) return null;
    final name = panelId.substring(StringConstants.usb.length);
    if (name.isEmpty) return null;
    return name;
  }

  static String _hex(int? value) {
    if (value == null) return '----';
    return value.toRadixString(16).padLeft(4, '0').toUpperCase();
  }
}
