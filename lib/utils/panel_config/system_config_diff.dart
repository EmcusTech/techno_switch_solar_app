import 'dart:typed_data';

import 'package:Technoswitch/config/structs/system_config_def.dart';
import 'package:Technoswitch/config/ui/access_config_options.dart';
import 'package:Technoswitch/config/ui/ext_out_config_options.dart';
import 'package:Technoswitch/config/ui/input_config_options.dart';
import 'package:Technoswitch/config/ui/panel_properties_config_ui_bridge.dart';
import 'package:Technoswitch/config/ui/relay_config_options.dart';
import 'package:Technoswitch/config/ui/sounder_config_options.dart';
import 'package:Technoswitch/config/ui/zone_config_options.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

class SystemConfigDiffRow {
  const SystemConfigDiffRow({
    required this.section,
    required this.option,
    required this.localValue,
    required this.panelValue,
  });

  final String section;
  final String option;
  final String localValue;
  final String panelValue;
}

class SystemConfigDiffResult {
  const SystemConfigDiffResult.loading()
    : isLoading = true,
      rows = const [],
      errorMessage = null;

  const SystemConfigDiffResult.ready(this.rows)
    : isLoading = false,
      errorMessage = null;

  const SystemConfigDiffResult.error(this.errorMessage)
    : isLoading = false,
      rows = const [];

  final bool isLoading;
  final List<SystemConfigDiffRow> rows;
  final String? errorMessage;
}

abstract final class SystemConfigDiff {
  static List<SystemConfigDiffRow> compare(
    SystemConfigDef local,
    SystemConfigDef panel,
  ) {
    final rows = <SystemConfigDiffRow>[];

    void add(
      String section,
      String option,
      Object? localValue,
      Object? panelValue, {
      bool sensitive = false,
    }) {
      final localText = localValue?.toString() ?? '';
      final panelText = panelValue?.toString() ?? '';
      if (localText == panelText) return;
      rows.add(
        SystemConfigDiffRow(
          section: section,
          option: option,
          localValue:
              sensitive && localText.isNotEmpty ? '********' : localText,
          panelValue:
              sensitive && panelText.isNotEmpty ? '********' : panelText,
        ),
      );
    }

    for (var i = 0; i < local.zones.length; i++) {
      final localZone = local.zones[i];
      final panelZone = panel.zones[i];
      final section = 'Zone ${i + 1}';
      add(section, 'Name', localZone.zoneText, panelZone.zoneText);
      add(
        section,
        'Type',
        ZoneConfigOptions.typeLabel(localZone.zoneType),
        ZoneConfigOptions.typeLabel(panelZone.zoneType),
      );
      add(
        section,
        'Enabled',
        ZoneConfigOptions.yesNoLabel(localZone.zoneEnable != 0),
        ZoneConfigOptions.yesNoLabel(panelZone.zoneEnable != 0),
      );
      add(
        section,
        'Test',
        ZoneConfigOptions.yesNoLabel(localZone.zoneTest != 0),
        ZoneConfigOptions.yesNoLabel(panelZone.zoneTest != 0),
      );
      add(
        section,
        'Mode',
        ZoneConfigOptions.modeLabel(localZone.zoneMode),
        ZoneConfigOptions.modeLabel(panelZone.zoneMode),
      );
      add(
        section,
        'Verification time',
        localZone.verifyTime,
        panelZone.verifyTime,
      );
    }

    for (var i = 0; i < local.inputs.length; i++) {
      final localInput = local.inputs[i];
      final panelInput = panel.inputs[i];
      const section = 'Input';
      add(section, 'Name', localInput.inputText, panelInput.inputText);
      add(
        section,
        'Group',
        InputConfigOptions.groupLabel(localInput.inputGrp),
        InputConfigOptions.groupLabel(panelInput.inputGrp),
      );
      add(
        section,
        'Function',
        InputConfigOptions.functionLabel(
          localInput.inputGrp,
          localInput.inputFunc,
        ),
        InputConfigOptions.functionLabel(
          panelInput.inputGrp,
          panelInput.inputFunc,
        ),
      );
      add(
        section,
        'Enabled',
        InputConfigOptions.yesNoLabel(localInput.inputEnable),
        InputConfigOptions.yesNoLabel(panelInput.inputEnable),
      );
      add(
        section,
        'Test',
        InputConfigOptions.yesNoLabel(localInput.inputTest),
        InputConfigOptions.yesNoLabel(panelInput.inputTest),
      );
      add(
        section,
        'Inverted',
        InputConfigOptions.yesNoLabel(localInput.inputInvert),
        InputConfigOptions.yesNoLabel(panelInput.inputInvert),
      );
    }

    for (var i = 0; i < local.relays.length; i++) {
      final localRelay = local.relays[i];
      final panelRelay = panel.relays[i];
      final section = 'Relay ${i + 1}';
      add(section, 'Name', localRelay.relayText, panelRelay.relayText);
      add(
        section,
        'Group',
        RelayConfigOptions.groupLabel(localRelay.relayGrp),
        RelayConfigOptions.groupLabel(panelRelay.relayGrp),
      );
      add(
        section,
        'Function',
        RelayConfigOptions.functionLabel(
          localRelay.relayGrp,
          localRelay.relayFunc,
        ),
        RelayConfigOptions.functionLabel(
          panelRelay.relayGrp,
          panelRelay.relayFunc,
        ),
      );
      add(section, 'Zone', localRelay.relayZone, panelRelay.relayZone);
      add(
        section,
        'Extinguishing output',
        localRelay.relayExtOut,
        panelRelay.relayExtOut,
      );
      add(
        section,
        'Enabled',
        RelayConfigOptions.yesNoLabel(localRelay.relayEnable != 0),
        RelayConfigOptions.yesNoLabel(panelRelay.relayEnable != 0),
      );
      add(
        section,
        'Test',
        RelayConfigOptions.yesNoLabel(localRelay.relayTest != 0),
        RelayConfigOptions.yesNoLabel(panelRelay.relayTest != 0),
      );
      add(
        section,
        'Pattern action',
        ExtOutConfigOptions.actionLabel(localRelay.patternAction),
        ExtOutConfigOptions.actionLabel(panelRelay.patternAction),
      );
      add(
        section,
        'Pattern countdown',
        localRelay.patternCountdown,
        panelRelay.patternCountdown,
      );
      add(
        section,
        'Pattern hold',
        localRelay.patternHold,
        panelRelay.patternHold,
      );
      add(
        section,
        'Pattern release',
        localRelay.patternRelease,
        panelRelay.patternRelease,
      );
    }

    final localExtOut = local.extOut;
    final panelExtOut = panel.extOut;
    const extOutSection = 'Extinguishing output';
    add(
      extOutSection,
      'Enabled',
      ExtOutConfigOptions.enabledLabel(localExtOut.extOutEnable),
      ExtOutConfigOptions.enabledLabel(panelExtOut.extOutEnable),
    );
    add(
      extOutSection,
      'Actuator type',
      ExtOutConfigOptions.actuatorTypeLabel(localExtOut.extOutType),
      ExtOutConfigOptions.actuatorTypeLabel(panelExtOut.extOutType),
    );
    add(
      extOutSection,
      'Function',
      ExtOutConfigOptions.functionLabel(localExtOut.extOutFunc),
      ExtOutConfigOptions.functionLabel(panelExtOut.extOutFunc),
    );
    add(
      extOutSection,
      'Automatic countdown',
      localExtOut.countdownAuto,
      panelExtOut.countdownAuto,
    );
    add(
      extOutSection,
      'Manual countdown',
      localExtOut.countdownMan,
      panelExtOut.countdownMan,
    );
    add(
      extOutSection,
      'Release time',
      localExtOut.releaseTime,
      panelExtOut.releaseTime,
    );
    add(
      extOutSection,
      'Reset delay',
      localExtOut.resetDelay,
      panelExtOut.resetDelay,
    );
    add(
      extOutSection,
      'Reset allowed',
      ExtOutConfigOptions.resetInCountLabel(localExtOut.resetInCount),
      ExtOutConfigOptions.resetInCountLabel(panelExtOut.resetInCount),
    );
    add(
      extOutSection,
      'Hold mode',
      ExtOutConfigOptions.holdCountLabel(localExtOut.holdCount),
      ExtOutConfigOptions.holdCountLabel(panelExtOut.holdCount),
    );
    add(
      extOutSection,
      'Action',
      ExtOutConfigOptions.actionLabel(localExtOut.action),
      ExtOutConfigOptions.actionLabel(panelExtOut.action),
    );

    for (var i = 0; i < local.sounders.length; i++) {
      final localSounder = local.sounders[i];
      final panelSounder = panel.sounders[i];
      final section = 'Sounder ${i + 1}';
      add(section, 'Name', localSounder.sounderText, panelSounder.sounderText);
      add(
        section,
        'Group',
        SounderConfigOptions.groupLabel(localSounder.sounderGrp),
        SounderConfigOptions.groupLabel(panelSounder.sounderGrp),
      );
      add(
        section,
        'Function',
        SounderConfigOptions.functionLabel(
          localSounder.sounderGrp,
          localSounder.sounderFunc,
        ),
        SounderConfigOptions.functionLabel(
          panelSounder.sounderGrp,
          panelSounder.sounderFunc,
        ),
      );
      add(section, 'Zone', localSounder.sounderZone, panelSounder.sounderZone);
      add(
        section,
        'Enabled',
        SounderConfigOptions.yesNoLabel(localSounder.sounderEnable != 0),
        SounderConfigOptions.yesNoLabel(panelSounder.sounderEnable != 0),
      );
      add(
        section,
        'Test',
        SounderConfigOptions.yesNoLabel(localSounder.sounderTest != 0),
        SounderConfigOptions.yesNoLabel(panelSounder.sounderTest != 0),
      );
      add(
        section,
        'Type',
        SounderConfigOptions.typeLabel(localSounder.sounderType == 0),
        SounderConfigOptions.typeLabel(panelSounder.sounderType == 0),
      );
      add(section, 'Delay', localSounder.delay, panelSounder.delay);
      add(
        section,
        'Delay enabled',
        SounderConfigOptions.yesNoLabel(localSounder.delayEnDis != 0),
        SounderConfigOptions.yesNoLabel(panelSounder.delayEnDis != 0),
      );
      add(
        section,
        'Advanced action',
        ExtOutConfigOptions.actionLabel(localSounder.advAction),
        ExtOutConfigOptions.actionLabel(panelSounder.advAction),
      );
      add(
        section,
        'Advanced countdown',
        localSounder.advCountdown,
        panelSounder.advCountdown,
      );
      add(section, 'Advanced hold', localSounder.advHold, panelSounder.advHold);
      add(
        section,
        'Advanced release',
        localSounder.advRelease,
        panelSounder.advRelease,
      );
    }

    final localPanel = local.panel;
    final panelPanel = panel.panel;
    final localGeneral = PanelPropertiesConfigUiBridge.toGeneralModuleCacheMap(
      localPanel,
    );
    final panelGeneral = PanelPropertiesConfigUiBridge.toGeneralModuleCacheMap(
      panelPanel,
    );
    final localService = PanelPropertiesConfigUiBridge.toServiceDueCacheMap(
      localPanel,
    );
    final panelService = PanelPropertiesConfigUiBridge.toServiceDueCacheMap(
      panelPanel,
    );
    add('Panel', 'Number', localPanel.panelNum, panelPanel.panelNum);
    add('Panel', 'Name', localPanel.panelName, panelPanel.panelName);
    add(
      'Panel',
      'Event reminder delay',
      localPanel.eventReminderDelay,
      panelPanel.eventReminderDelay,
    );
    add(
      'Panel',
      'Reminder enabled',
      localPanel.remEnable == 0 ? StringConstants.no : StringConstants.yes,
      panelPanel.remEnable == 0 ? StringConstants.no : StringConstants.yes,
    );
    add(
      'General',
      'Level timeout',
      localPanel.lvlTimeout,
      panelPanel.lvlTimeout,
    );
    for (final key in localGeneral.keys) {
      add('General', key, localGeneral[key], panelGeneral[key]);
    }
    for (final key in localService.keys) {
      add('Service due', key, localService[key], panelService[key]);
    }
    add(
      'Service due',
      'Company',
      localPanel.companyName,
      panelPanel.companyName,
    );
    add(
      'Service due',
      'Contact',
      localPanel.serviceContact,
      panelPanel.serviceContact,
    );

    for (var i = 0; i < local.accessLevels.length; i++) {
      final localAccess = local.accessLevels[i];
      final panelAccess = panel.accessLevels[i];
      final section = 'Access level ${i + 1}';
      add(
        section,
        'Access level',
        AccessConfigOptions.accessLevelLabel(localAccess.accessLevel),
        AccessConfigOptions.accessLevelLabel(panelAccess.accessLevel),
      );
      add(
        section,
        'Name',
        localAccess.accessLevelName,
        panelAccess.accessLevelName,
      );
      add(
        section,
        'Code',
        localAccess.accessCode,
        panelAccess.accessCode,
        sensitive: true,
      );
    }

    final localBle = local.ble.toCacheMap();
    final panelBle = panel.ble.toCacheMap();
    for (final key in localBle.keys) {
      final localValue = localBle[key];
      final panelValue = panelBle[key];
      if (key == 'bleEnable' || key == 'bleAdvEnable') {
        add(
          'Bluetooth',
          key,
          localValue == 0 ? StringConstants.no : StringConstants.yes,
          panelValue == 0 ? StringConstants.no : StringConstants.yes,
        );
      } else {
        add('Bluetooth', key, localValue, panelValue);
      }
    }

    return rows;
  }

  static SystemConfigDef parseImage(List<int> image) {
    if (image.length < SystemConfigDef.byteLength) {
      throw ArgumentError(
        'System config image is ${image.length} bytes, expected at least '
        '${SystemConfigDef.byteLength}',
      );
    }
    final bytes = Uint8List.fromList(
      image.sublist(0, SystemConfigDef.byteLength),
    );
    final calculated = SystemConfigDef.crc16Ccitt(
      bytes.sublist(0, SystemConfigDef.byteLength - SystemConfigDef.crcLength),
    );
    final stored = SystemConfigDef.readStoredCrc(bytes) & 0xFFFF;
    if (calculated != stored) {
      throw const FormatException('System config CRC does not match.');
    }
    return SystemConfigDef.fromBytes(bytes);
  }
}
