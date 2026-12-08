import 'dart:typed_data';

import 'package:Technoswitch/ble/ble_manager.dart';
import 'package:Technoswitch/config/ble/config_setup_payload.dart';
import 'package:Technoswitch/config/structs/panel_access_lvl_cfg_def.dart';
import 'package:Technoswitch/config/system_config_limits.dart';
import 'package:Technoswitch/models/access_code_mode_model.dart';
import 'package:Technoswitch/utils/peripherals/defaults/access_code_defaults.dart';

/// SETUP_ACCESS_CODE data section inside the 216-byte BLE frame.
///
/// One command carries a single `st_panel_access_lvl_def` (31 bytes) at [13].
abstract final class PanelAccessLvlSetupPayload {
  static const int commandOffset = ConfigSetupPayload.commandOffset;
  static const int structOffset = ConfigSetupPayload.structOffset;

  static const int byteLength = PanelAccessLvlCfgDef.byteLength;

  static PanelAccessLvlCfgDef fromBleManager(BleManager manager, int index) {
    if (index < 0 || index >= SystemConfigLimits.maxPanelAccCodeNo) {
      throw RangeError(
        'access code index must be 0..${SystemConfigLimits.maxPanelAccCodeNo - 1}, got $index',
      );
    }

    final list = manager.accessCodeSetupDataList.value;
    final accessCodeNo = index + 1;
    if (index >= list.length) {
      return PanelAccessLvlCfgDef.fromSetupData(
        AccessCodeDefaults.slot(index),
      );
    }

    final data = list[index];
    return PanelAccessLvlCfgDef(
      accessCodeNo: accessCodeNo,
      accessLevel: data.accessLevel,
      accessLevelName: data.accessLevelName,
      accessCode: data.accessCode,
    );
  }

  static void applyToBleManager(
    BleManager manager,
    int index,
    PanelAccessLvlCfgDef config,
  ) {
    if (index < 0 || index >= SystemConfigLimits.maxPanelAccCodeNo) {
      throw RangeError(
        'access code index must be 0..${SystemConfigLimits.maxPanelAccCodeNo - 1}, got $index',
      );
    }

    final updated = List<AccessCodeSetupData>.from(
      manager.accessCodeSetupDataList.value,
    );
    while (updated.length < SystemConfigLimits.maxPanelAccCodeNo) {
      updated.add(AccessCodeDefaults.slot(updated.length));
    }
    updated[index] = config.toSetupData();
    manager.accessCodeSetupDataList.value = updated;
  }

  static AccessCodeSetupData readSetupDataFromPacket(List<int> payload) {
    return readFromPacket(payload).toSetupData();
  }

  static void writeToPacket(Uint8List packet, PanelAccessLvlCfgDef config) {
    ConfigSetupPayload.writeStruct(packet, config.toBytes());
  }

  static PanelAccessLvlCfgDef readFromPacket(List<int> payload) {
    return PanelAccessLvlCfgDef.fromBytes(
      ConfigSetupPayload.readStructBytes(payload, byteLength),
    );
  }
}
