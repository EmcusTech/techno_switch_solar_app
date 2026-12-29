import 'package:flutter_test/flutter_test.dart';
import 'package:Technoswitch/config/structs/ble_module_cfg_def.dart';
import 'package:Technoswitch/config/structs/ext_out_cfg_def.dart';
import 'package:Technoswitch/config/structs/input_cfg_def.dart';
import 'package:Technoswitch/config/structs/panel_access_lvl_cfg_def.dart';
import 'package:Technoswitch/config/structs/panel_properties_cfg_def.dart';
import 'package:Technoswitch/config/structs/relay_cfg_def.dart';
import 'package:Technoswitch/config/structs/sounder_cfg_def.dart';
import 'package:Technoswitch/config/structs/system_config_def.dart';
import 'package:Technoswitch/config/structs/zone_cfg_def.dart';
import 'package:Technoswitch/config/system_config_limits.dart';
import 'package:Technoswitch/config/ui/zone_config_options.dart';
import 'package:Technoswitch/utils/panel_config/system_config_diff.dart';

SystemConfigDef _config({required int zoneType, required String accessCode}) {
  return SystemConfigDef(
    zones: [
      for (var i = 0; i < SystemConfigLimits.maxZoneSupport; i++)
        ZoneCfgDef(zoneNum: i + 1, zoneType: i == 0 ? zoneType : 0),
    ],
    inputs: List.generate(
      SystemConfigLimits.maxInputSupport,
      (_) => const InputCfgDef(),
    ),
    relays: List.generate(
      SystemConfigLimits.maxRelaySupport,
      (i) => RelayCfgDef(relayNum: i + 1),
    ),
    extOut: const ExtOutCfgDef(),
    sounders: List.generate(
      SystemConfigLimits.maxSounderSupport,
      (i) => SounderCfgDef(sounderNum: i + 1),
    ),
    ble: const BleModuleCfgDef(),
    panel: const PanelPropertiesCfgDef(),
    accessLevels: [
      for (var i = 0; i < SystemConfigLimits.maxPanelAccCodeNo; i++)
        PanelAccessLvlCfgDef(
          accessCodeNo: i + 1,
          accessCode: i == 0 ? accessCode : '',
        ),
    ],
  );
}

void main() {
  test('compares decoded options and masks access codes', () {
    final local = SystemConfigDiff.parseImage(
      _config(zoneType: 0, accessCode: '1234').toBytes(),
    );
    final panel = SystemConfigDiff.parseImage(
      _config(zoneType: 1, accessCode: '5678').toBytes(),
    );

    final rows = SystemConfigDiff.compare(local, panel);

    final zoneType = rows.singleWhere(
      (row) => row.section == 'Zone 1' && row.option == 'Type',
    );
    expect(zoneType.localValue, ZoneConfigOptions.typeLabel(0));
    expect(zoneType.panelValue, ZoneConfigOptions.typeLabel(1));

    final accessCode = rows.singleWhere((row) => row.option == 'Code');
    expect(accessCode.localValue, '********');
    expect(accessCode.panelValue, '********');
    expect(rows, hasLength(2));
  });
}
