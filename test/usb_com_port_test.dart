import 'package:flutter_test/flutter_test.dart';
import 'package:Technoswitch/usb/usb_com_port.dart';

void main() {
  test(
    'deduplicates COM names case-insensitively and preserves port order',
    () {
      const first = UsbComPort(
        name: 'COM3',
        vendorId: 0x045B,
        productId: 0x2014,
        isUsbTransport: true,
      );
      const duplicate = UsbComPort(name: 'com3');
      const other = UsbComPort(name: 'COM4');

      final ports = UsbComPort.deduplicateByName([first, duplicate, other]);

      expect(ports, [first, other]);
      expect(first.subtitle, 'VID 045B   PID 2014');
      expect(first.identitySummary, 'COM3   VID 045B   PID 2014');
    },
  );
}
