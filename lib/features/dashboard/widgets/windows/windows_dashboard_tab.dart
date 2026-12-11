import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_app_bar.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_content.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_engineering_mode_view.dart';
import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/dashboard_shell.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';

class WindowsDashboardTab extends StatelessWidget {
  const WindowsDashboardTab({
    super.key,
    required this.controller,
    required this.onExport,
  });

  final ProjectDashboardController controller;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final process = controller.bleController.bleProcess;
    return ValueListenableBuilder<bool>(
      valueListenable: process.sessionAccessCodeReady,
      builder: (context, sessionReady, _) {
        return ValueListenableBuilder<int>(
          valueListenable: process.sessionAccessLevel,
          builder: (context, level, _) {
            final engineering =
                sessionReady &&
                level == BleConstants.accessKeyLevel.level4;
            return DashboardShell(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WindowsDashboardAppBar(
                    controller: controller,
                    onBack: controller.handleBackNavigation,
                    onExport: onExport,
                    engineeringMode: engineering,
                  ),
                  if (engineering)
                    Expanded(
                      child: WindowsEngineeringModeView(
                        controller: controller,
                      ),
                    )
                  else
                    WindowsDashboardContent(controller: controller),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
