import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_engineering_action_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

/// Default All confirmation. The factory-default packet is sent from Start.
class WindowsDefaultAllView extends StatelessWidget {
  const WindowsDefaultAllView({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return WindowsEngineeringActionView(
      controller: controller,
      major: BleConstants.engineeringMajor.defaultConfig,
      headerIcon: AssetConstants.engModeDefaultCardIcon,
      title: StringConstants.defaultAll,
      subtitle: StringConstants.defaultAllScreenSubtitle,
      baseIcon: AssetConstants.engModeDefaultAllBaseIcon,
      successIcon: AssetConstants.engModeDefaultAllSuccessIcon,
      failedIcon: AssetConstants.engModeDefaultAllFailedIcon,
      warningIcon: AssetConstants.engModeDefaultAllWarningIcon,
      confirmTitle: StringConstants.restoreFactoryDefaults,
      confirmHint: StringConstants.restoreFactoryDefaultsHint,
      confirmNote: StringConstants.allCustomSettingsRemoved,
      startLabel: StringConstants.startDefaultAll,
      successTitle: StringConstants.allDefaultsRestoredSuccessfully,
      successMessage: StringConstants.allDefaultSettingsRestored,
      failedTitle: StringConstants.panelDefaultFailed,
      failedMessage: StringConstants.panelDefaultFailedReason,
    );
  }
}
