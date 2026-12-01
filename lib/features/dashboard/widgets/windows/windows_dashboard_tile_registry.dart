import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_tile_actions.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_peripheral_tile.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

abstract final class WindowsDashboardTileRegistry {
  static List<WindowsDashboardTileConfig> overviewTiles(
    ProjectDashboardController controller,
  ) {
    return [
      WindowsDashboardTileConfig(
        label: StringConstants.sndRelayPattern,
        iconPath: AssetConstants.sndRelayPatternIcon,
        onTap:
            () => ProjectDashboardTileActions.openSounderAdvanced(controller),
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.relays,
        iconPath: AssetConstants.peripheralRelayIcon,
        onTap: () => ProjectDashboardTileActions.openRelays(controller),
        iconHeight: 34.r,
        iconWidth: 34.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.inputs,
        iconPath: AssetConstants.peripheralInputIcon,
        onTap: () => ProjectDashboardTileActions.openInputs(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.zones,
        iconPath: AssetConstants.peripheralZonesIcon,
        onTap: () => ProjectDashboardTileActions.openZones(controller),
        iconHeight: 22.r,
        iconWidth: 22.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.sounders,
        iconPath: AssetConstants.peripheralSounderIcon,
        onTap: () => ProjectDashboardTileActions.openSounders(controller),
        iconHeight: 22.r,
        iconWidth: 22.r,
      ),

      WindowsDashboardTileConfig(
        label: StringConstants.radio,
        iconPath: AssetConstants.peripheralProgHoldIcon,
        isDisabled: true,
        onTap: () => ProjectDashboardTileActions.openRadio(controller),
        iconHeight: 24.r,
        iconWidth: 24.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.moduleInfo,
        iconPath: AssetConstants.peripheralAuxIcon,
        isDisabled: !DemoBle.enabled,
        onTap: () => ProjectDashboardTileActions.openModuleInfo(controller),
        iconHeight: 32.r,
        iconWidth: 32.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.lBus,
        iconPath: AssetConstants.peripheralLBusIcon,
        isDisabled: !DemoBle.enabled,
        onTap: () => ProjectDashboardTileActions.openLBus(controller),
        iconHeight: 22.r,
        iconWidth: 22.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.extOut2,
        iconPath: AssetConstants.peripheralExtOutIcon,
        onTap: () => ProjectDashboardTileActions.openExtOut(controller),
        iconHeight: 32.r,
        iconWidth: 32.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.liveEvents,
        iconPath: AssetConstants.liveLogsIcon,
        onTap: () => ProjectDashboardTileActions.openLiveEvents(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
    ];
  }

  static List<WindowsDashboardTileConfig> panelActionTiles(
    ProjectDashboardController controller,
  ) {
    return [
      WindowsDashboardTileConfig(
        label: StringConstants.eventLog,
        iconPath: AssetConstants.panelActionEventLogIcon,
        onTap: () => ProjectDashboardTileActions.openEventLog(controller),
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.fwUpgrade,
        iconPath: AssetConstants.firmwareIcon,
        // isDisabled: true,
        onTap:
            () => ProjectDashboardTileActions.openFirmwareUpgrade(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.serviceDue,
        iconPath: AssetConstants.panelActionServiceDueIcon,
        onTap: () => ProjectDashboardTileActions.openServiceDue(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.accessCode,
        iconPath: AssetConstants.panelActionAccessCodeIcon,
        onTap: () => ProjectDashboardTileActions.openAccessCode(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.panelInfo,
        iconPath: AssetConstants.panelActionPanelInfoIcon,
        onTap: () => ProjectDashboardTileActions.openPanelInfo(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.dateTime,
        iconPath: AssetConstants.panelActionPanelInfoIcon,
        onTap: () => ProjectDashboardTileActions.openDateTime(controller),
        iconHeight: 28.r,
        iconWidth: 28.r,
      ),
      WindowsDashboardTileConfig(
        label: 'General',
        iconPath: AssetConstants.panelActionGeneralModuleIcon,
        iconHeight: 36.r,
        iconWidth: 36.r,
        onTap: () => ProjectDashboardTileActions.openGeneralModule(controller),
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.liveDataIsBeingStreamedFromTheDeviceInRealTime,
        iconPath: AssetConstants.diagnosticIcon,
        // isDisabled: true,
        onTap:
            () => ProjectDashboardTileActions.openLiveDiagnostics(controller),
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.walkTest,
        iconPath: AssetConstants.walkTestIcon,
        // isDisabled: true,
        iconHeight: 32.r,
        iconWidth: 32.r,
        onTap: () => ProjectDashboardTileActions.openWalkTest(controller),
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.configLog,
        iconPath: AssetConstants.panelActionConfigLogIcon,
        isDisabled: true,
        onTap: () => ProjectDashboardTileActions.openConfigLog(controller),
      ),
      WindowsDashboardTileConfig(
        label: StringConstants.testMode,
        iconPath: AssetConstants.peripheralProgHoldIcon,
        // isDisabled: true,
        iconHeight: 24.r,
        iconWidth: 24.r,
        onTap: () => ProjectDashboardTileActions.openTestMode(controller),
      ),
    ];
  }
}
