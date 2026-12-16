import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/engineering_mode/widgets/windows_component_tests_view.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_name_utils.dart';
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
                      const SizedBox(height: 16),
                      _PanelDetails(controller: widget.controller),
                      const SizedBox(height: 28),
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

class _PanelDetails extends StatelessWidget {
  const _PanelDetails({required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final process = controller.bleController.bleProcess;
    return ValueListenableBuilder<String>(
      valueListenable: controller.selectedDemoPanelName,
      builder: (context, selectedName, _) {
        return ValueListenableBuilder<String>(
          valueListenable: process.receivedPanelName,
          builder: (context, reportedName, _) {
            return ValueListenableBuilder<String>(
              valueListenable: process.receivedFirmwareVersion,
              builder: (context, firmware, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: controller.ble.isConnectedNotifier,
                  builder: (context, isConnected, _) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          AssetConstants.panelIconImage,
                          height: 52,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _panelTitle(selectedName, reportedName),
                                style: StyleConstants.black16w700Style,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${StringConstants.versionPrefix}${_versionLabel(firmware)}',
                                style: StyleConstants.textGray14w400Style,
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      text: StringConstants.status4,
                                      style: StyleConstants.textGray14w400Style,
                                      children: [
                                        TextSpan(
                                          text:
                                              isConnected
                                                  ? StringConstants.connected
                                                      .toLowerCase()
                                                  : StringConstants.disconnected
                                                      .toLowerCase(),
                                          style:
                                              isConnected
                                                  ? StyleConstants
                                                      .success14w500Style
                                                  : StyleConstants
                                                      .primary14w500Style,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isConnected) ...[
                                    const SizedBox(width: 14),
                                    _DisconnectButton(
                                      onPressed:
                                          controller.confirmAndDisconnect,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  String _panelTitle(String selectedName, String reportedName) {
    final reported = reportedName.trim();
    final panelId =
        controller.bleController.bleProcess.receivedPanelId.value.trim();
    final usbIdentity = controller.usbPortName != null && panelId.isNotEmpty;
    if (selectedName != 'Panel 1') return selectedName;
    if (usbIdentity && reported.isNotEmpty) return reported;
    if (reported.isNotEmpty) return reported;
    final prefix = BleNameUtils.getDisplayPrefixFromBleName(
      controller.panelName,
    );
    if (prefix.trim().isNotEmpty) return prefix;
    return controller.panelName;
  }

  String _versionLabel(String firmware) {
    final raw =
        firmware.trim().isNotEmpty
            ? firmware.trim()
            : (DemoBle.enabled ? DemoBle.firmwareVersion : '');
    if (raw.isEmpty) return '-';
    final parts = raw.split('.');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0]}.${parts[1]}';
    }
    return raw;
  }
}

class _DisconnectButton extends StatelessWidget {
  const _DisconnectButton({required this.onPressed});

  final Future<bool> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ColorConstants.primary,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            StringConstants.disconnect,
            style: StyleConstants.white12w600Style,
          ),
        ),
      ),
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
            icon: Icons.chat_bubble_outline,
            title: StringConstants.engineeringTest,
            subtitle: StringConstants.engineeringTestSubtitle,
            onTap: onTest,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ActionCard(
            icon: Icons.home_outlined,
            title: StringConstants.defaultAll,
            subtitle: StringConstants.defaultAllSubtitle,
            onTap: onDefault,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ActionCard(
            icon: Icons.history,
            title: StringConstants.clearEvents,
            subtitle: StringConstants.clearEventsSubtitle,
            onTap: onClearEvents,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ActionCard(
            icon: Icons.refresh,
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
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F4F5),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 12, 18),
          child: Row(
            children: [
              Icon(icon, color: ColorConstants.textGray, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: StyleConstants.black16w600Style),
                    const SizedBox(height: 4),
                    Text(subtitle, style: StyleConstants.textGray14w400Style),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: ColorConstants.textDisabled,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
