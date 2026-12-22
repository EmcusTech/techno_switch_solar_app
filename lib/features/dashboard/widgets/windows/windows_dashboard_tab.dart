import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_app_bar.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_content.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_engineering_mode_view.dart';
import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/dashboard_shell.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';

class WindowsDashboardTab extends StatefulWidget {
  const WindowsDashboardTab({
    super.key,
    required this.controller,
    required this.onExport,
  });

  final ProjectDashboardController controller;
  final VoidCallback onExport;

  @override
  State<WindowsDashboardTab> createState() => _WindowsDashboardTabState();
}

class _WindowsDashboardTabState extends State<WindowsDashboardTab> {
  bool _componentTests = false;
  bool _defaultAll = false;
  bool _clearEvents = false;
  bool _restartPanel = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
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
            final bool innerScreen =
                _componentTests || _defaultAll || _clearEvents || _restartPanel;
            if (!engineering && innerScreen) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted &&
                    (_componentTests ||
                        _defaultAll ||
                        _clearEvents ||
                        _restartPanel)) {
                  setState(() {
                    _componentTests = false;
                    _defaultAll = false;
                    _clearEvents = false;
                    _restartPanel = false;
                  });
                }
              });
            }
            return DashboardShell(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WindowsDashboardAppBar(
                    controller: controller,
                    onBack: controller.handleBackNavigation,
                    onExport: widget.onExport,
                    engineeringMode: engineering,
                    onEngineeringCrumb:
                        engineering &&
                                (_componentTests ||
                                    _defaultAll ||
                                    _clearEvents ||
                                    _restartPanel)
                            ? () => setState(() {
                              _componentTests = false;
                              _defaultAll = false;
                              _clearEvents = false;
                              _restartPanel = false;
                            })
                            : null,
                  ),
                  if (engineering)
                    Expanded(
                      child: WindowsEngineeringModeView(
                        controller: controller,
                        showTests: _componentTests,
                        showDefaultAll: _defaultAll,
                        showClearEvents: _clearEvents,
                        showRestart: _restartPanel,
                        onOpenTests:
                            () => setState(() => _componentTests = true),
                        onOpenDefault: () => setState(() => _defaultAll = true),
                        onOpenClearEvents:
                            () => setState(() => _clearEvents = true),
                        onOpenRestart:
                            () => setState(() => _restartPanel = true),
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
