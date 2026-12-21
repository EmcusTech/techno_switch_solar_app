import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_panel_header.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_component_tests_view.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_clear_events_view.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_default_all_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:flutter_svg/svg.dart';

/// Engineering Mode body. Test, Default All, and Clear Events open their own
/// screens. Restart sends its major command when tapped.
class WindowsEngineeringModeView extends StatelessWidget {
  const WindowsEngineeringModeView({
    super.key,
    required this.controller,
    required this.showTests,
    required this.showDefaultAll,
    required this.showClearEvents,
    required this.onOpenTests,
    required this.onOpenDefault,
    required this.onOpenClearEvents,
  });

  final ProjectDashboardController controller;
  final bool showTests;
  final bool showDefaultAll;
  final bool showClearEvents;
  final VoidCallback onOpenTests;
  final VoidCallback onOpenDefault;
  final VoidCallback onOpenClearEvents;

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
            showTests
                ? WindowsComponentTestsView(controller: controller)
                : showDefaultAll
                ? WindowsDefaultAllView(controller: controller)
                : showClearEvents
                ? WindowsClearEventsView(controller: controller)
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
                      WindowsDashboardPanelHeader(controller: controller),
                      const SizedBox(height: 24),
                      Divider(color: ColorConstants.borderMedium, height: 1),
                      const SizedBox(height: 24),
                      _ActionRow(
                        onTest: onOpenTests,
                        onRestart:
                            () => _sendMajor(
                              BleConstants.engineeringMajor.restartPanel,
                            ),
                        onDefault: onOpenDefault,
                        onClearEvents: onOpenClearEvents,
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
      await controller.bleController.bleProcess.sendEngineeringMajor(major);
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
