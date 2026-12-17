import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_panel_header.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_component_tests_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:flutter_svg/svg.dart';

/// Engineering Mode body. Test opens the component tests. The other cards send
/// their major command when tapped.
class WindowsEngineeringModeView extends StatefulWidget {
  const WindowsEngineeringModeView({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  State<WindowsEngineeringModeView> createState() =>
      _WindowsEngineeringModeViewState();
}

class _WindowsEngineeringModeViewState
    extends State<WindowsEngineeringModeView> {
  bool _showTests = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: ColorConstants.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child:
            _showTests
                ? WindowsComponentTestsView(
                  controller: widget.controller,
                  onBack: () => setState(() => _showTests = false),
                )
                : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _EngineeringHeader(),
                      const SizedBox(height: 28),
                      Text(
                        StringConstants.panelDetails,
                        style: StyleConstants.black16w700Style,
                      ),
                      const SizedBox(height: 8),
                      WindowsDashboardPanelHeader(
                        controller: widget.controller,
                      ),
                      const SizedBox(height: 24),
                      Divider(color: ColorConstants.borderMedium, height: 1),
                      const SizedBox(height: 24),
                      _ActionRow(
                        onTest: () => setState(() => _showTests = true),
                        onRestart:
                            () => _sendMajor(
                              BleConstants.engineeringMajor.restartPanel,
                            ),
                        onDefault:
                            () => _sendMajor(
                              BleConstants.engineeringMajor.defaultConfig,
                            ),
                        onClearEvents:
                            () => _sendMajor(
                              BleConstants.engineeringMajor.eraseEventLogs,
                            ),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  Future<void> _sendMajor(int major) async {
    if (DemoBle.enabled) return;
    try {
      await widget.controller.bleController.bleProcess.sendEngineeringMajor(
        major,
      );
    } catch (_) {}
  }
}

class _EngineeringHeader extends StatelessWidget {
  const _EngineeringHeader();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 160,
        child: Stack(
          children: [
            Container(
              height: 140,
              color: const Color(0xFFF8F8FA),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 0, 0),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: const _GearBadge(),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            StringConstants.engineeringMode,
                            style: StyleConstants.black20w700Style,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            StringConstants.engineeringModeSubtitle,
                            style: StyleConstants.textGray14w400Style,
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SvgPicture.asset(AssetConstants.engModeBgIcon),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 20,
              bottom: 0,
              child: Align(
                alignment: Alignment.bottomRight,
                child: SvgPicture.asset(
                  AssetConstants.panelIcon,
                  height: 140,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GearBadge extends StatelessWidget {
  const _GearBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      // decoration: const BoxDecoration(
      //   color: Color(0xFFFDE8EA),
      //   shape: BoxShape.circle,
      // ),
      child: SvgPicture.asset(AssetConstants.engModeIconSvg),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.onTest,
    required this.onRestart,
    required this.onDefault,
    required this.onClearEvents,
  });

  final VoidCallback onTest;
  final VoidCallback onRestart;
  final VoidCallback onDefault;
  final VoidCallback onClearEvents;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _ActionCard(
            svgPath: AssetConstants.engModeTestCardIcon,
            title: StringConstants.engineeringTest,
            subtitle: StringConstants.engineeringTestSubtitle,
            onTap: onTest,
          ),
        ),
        const SizedBox(width: 60),
        Expanded(
          child: _ActionCard(
            svgPath: AssetConstants.engModeDefaultCardIcon,
            title: StringConstants.defaultAll,
            subtitle: StringConstants.defaultAllSubtitle,
            onTap: onDefault,
          ),
        ),
        const SizedBox(width: 60),
        Expanded(
          child: _ActionCard(
            svgPath: AssetConstants.engModeClearCardIcon,
            title: StringConstants.clearEvents,
            subtitle: StringConstants.clearEventsSubtitle,
            onTap: onClearEvents,
          ),
        ),
        const SizedBox(width: 60),
        Expanded(
          child: _ActionCard(
            svgPath: AssetConstants.engModeRestartCardIcon,
            title: StringConstants.restartPanel,
            subtitle: StringConstants.restartPanelSubtitle,
            onTap: onRestart,
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.svgPath,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String svgPath;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F4F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.borderMedium),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 12, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(svgPath),
                  Spacer(),
                  SvgPicture.asset(AssetConstants.engModeArrowCardIcon),
                ],
              ),
              SizedBox(height: 30),
              Text(title, style: StyleConstants.black20w600Style),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: StyleConstants.textGray16w400Style.copyWith(
                  color: ColorConstants.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
