import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:Technoswitch/config/ble/module_id_payload.dart';
import 'package:Technoswitch/config/structs/module_id_data_def.dart';

void main() {
  test('reads the config CRC after the panel-ID terminator', () {
    final packet = Uint8List(
      ModuleIdPayload.structOffset + ModuleIdDataDef.byteLength,
    );
    packet[ModuleIdPayload.structOffset + 30] = 0x50;
    packet[ModuleIdPayload.structOffset + 31] = 0x31;
    packet[ModuleIdPayload.structOffset + 42] = 0x00;
    packet[ModuleIdPayload.structOffset + 43] = 0x74;
    packet[ModuleIdPayload.structOffset + 44] = 0xB1;

    final moduleId = ModuleIdPayload.readFromPacket(packet);

    expect(moduleId.panelId, 'P1');
    expect(moduleId.systemConfigCrc, 0xB174);
  });

  test('keeps parsing legacy module-ID data without a config CRC', () {
    final packet = Uint8List(
      ModuleIdPayload.structOffset + ModuleIdDataDef.legacyByteLength,
    );

    final moduleId = ModuleIdPayload.readFromPacket(packet);

    expect(moduleId.systemConfigCrc, isNull);
  });
}
