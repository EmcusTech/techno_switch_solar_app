import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_engineering_action_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

/// Restart Panel confirmation. Start sends the packet and does not wait
/// for a reply, because the panel disconnects while it reboots.
class WindowsRestartPanelView extends StatelessWidget {
  const WindowsRestartPanelView({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return WindowsEngineeringActionView(
      controller: controller,
      major: BleConstants.engineeringMajor.restartPanel,
      headerIcon: AssetConstants.engModeRestartCardIcon,
      title: StringConstants.restartPanel,
      subtitle: StringConstants.restartPanelSubtitle,
      baseIcon: AssetConstants.engModeRestartPanelBaseIcon,
      warningIcon: AssetConstants.engModeDefaultAllWarningIcon,
      confirmTitle: StringConstants.restartThePanel,
      confirmHint: StringConstants.restartPanelHint,
      confirmNote: StringConstants.restartPanelConnectionDrops,
      startLabel: StringConstants.startRestartPanel,
      waitForReply: false,
      sentTitle: StringConstants.panelShouldReboot,
      sentMessage: StringConstants.panelShouldRebootMessage,
    );
  }
}
