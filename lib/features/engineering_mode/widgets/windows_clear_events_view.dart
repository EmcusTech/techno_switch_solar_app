import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_engineering_action_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

/// Clear Events confirmation. The erase packet is sent from Start.
class WindowsClearEventsView extends StatelessWidget {
  const WindowsClearEventsView({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return WindowsEngineeringActionView(
      controller: controller,
      major: BleConstants.engineeringMajor.eraseEventLogs,
      headerIcon: AssetConstants.engModeClearCardIcon,
      title: StringConstants.clearEvents,
      subtitle: StringConstants.clearEventsSubtitle,
      baseIcon: AssetConstants.engModeClearEventsBaseIcon,
      successIcon: AssetConstants.engModeClearEventsSuccessIcon,
      failedIcon: AssetConstants.engModeClearEventsFailedIcon,
      warningIcon: AssetConstants.engModeDefaultAllWarningIcon,
      confirmTitle: StringConstants.clearEventLogs,
      confirmHint: StringConstants.clearEventLogsHint,
      confirmNote: StringConstants.allStoredEventLogsRemoved,
      startLabel: StringConstants.startClearEvents,
      successTitle: StringConstants.eventLogsClearedSuccessfully,
      successMessage: StringConstants.allStoredEventLogsCleared,
      failedTitle: StringConstants.clearEventsFailed,
      failedMessage: StringConstants.panelDefaultFailedReason,
    );
  }
}
