import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_panel_header.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_component_tests_view.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_clear_events_view.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_default_all_view.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_restart_panel_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:flutter_svg/svg.dart';

/// Engineering Mode body. Test, Default All, Clear Events, and Restart Panel
/// open their own screens.
class WindowsEngineeringModeView extends StatelessWidget {
  const WindowsEngineeringModeView({
    super.key,
    required this.controller,
    required this.showTests,
    required this.showDefaultAll,
    required this.showClearEvents,
    required this.showRestart,
    required this.onOpenTests,
    required this.onOpenDefault,
    required this.onOpenClearEvents,
    required this.onOpenRestart,
  });

  final ProjectDashboardController controller;
  final bool showTests;
  final bool showDefaultAll;
  final bool showClearEvents;
  final bool showRestart;
  final VoidCallback onOpenTests;
  final VoidCallback onOpenDefault;
  final VoidCallback onOpenClearEvents;
  final VoidCallback onOpenRestart;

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
                : showRestart
                ? WindowsRestartPanelView(controller: controller)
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
                        onRestart: onOpenRestart,
                        onDefault: onOpenDefault,
                        onClearEvents: onOpenClearEvents,
                      ),
                    ],
                  ),
                ),
      ),
    );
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

class _ActionCard extends StatefulWidget {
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
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final Color accent = ColorConstants.primary;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        decoration: BoxDecoration(
          color: _hovered ? const Color(0xFFFDE9EA) : const Color(0xFFF4F4F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hovered ? accent : ColorConstants.borderMedium,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 12, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      widget.svgPath,
                      color: _hovered ? accent : null,
                    ),
                    Spacer(),
                    SvgPicture.asset(AssetConstants.engModeArrowCardIcon),
                  ],
                ),
                SizedBox(height: 30),
                Text(
                  widget.title,
                  style: StyleConstants.black20w600Style.copyWith(
                    color: _hovered ? accent : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.subtitle,
                  style: StyleConstants.textGray16w400Style.copyWith(
                    color: ColorConstants.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
