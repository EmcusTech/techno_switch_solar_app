import 'dart:typed_data';

import 'package:Technoswitch/config/ble/config_setup_payload.dart';
import 'package:Technoswitch/config/structs/module_id_data_def.dart';

/// Module-id response data inside the legacy command layout.
///
/// `st_module_id_data_def` starts at [13]; the CRC follows the 42-byte legacy
/// structure and its panel-ID terminator.
abstract final class ModuleIdPayload {
  static const int structOffset = ConfigSetupPayload.structOffset;
  static const int byteLength = ModuleIdDataDef.byteLength;

  static ModuleIdDataDef readFromPacket(List<int> payload) {
    return ModuleIdDataDef.fromBytes(
      Uint8List.fromList(payload),
      offset: structOffset,
    );
  }

  static void logResponse(List<int> payload) {
    try {
      final config = readFromPacket(payload);
      final crc = config.systemConfigCrc;
      final crcText =
          crc == null
              ? 'unavailable'
              : '0x${crc.toRadixString(16).padLeft(4, '0').toUpperCase()}';
      print(
        'MODULE_ID st_module_id_data_def: '
        'moduleTypeId=${config.moduleTypeId} '
        'moduleType=${config.moduleType} '
        'moduleRev=${config.moduleRev} '
        'moduleName="${config.moduleName}" '
        'hardware=${config.hdwMajor}.${config.hdwMinor}.${config.hdwOption}.${config.hdwVrsn} '
        'software=${config.swMajor}.${config.swMinor}.${config.swRelease}.${config.swBuild} '
        'swDate=${config.swDate} '
        'swYear=${config.swYear} '
        'swMonth=${config.swMonth} '
        'swDay=${config.swDay} '
        'protocol=${config.swProtocol} '
        'panelId="${config.panelId}" '
        'systemConfigCrc=$crcText',
      );
    } catch (e) {
      print('MODULE_ID st_module_id_data_def: failed to read response: $e');
    }
  }
}
