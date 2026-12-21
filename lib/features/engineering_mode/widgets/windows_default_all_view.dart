import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:flutter_svg/svg.dart';

/// Default All confirmation. The factory-default packet is sent from Start.
class WindowsDefaultAllView extends StatefulWidget {
  const WindowsDefaultAllView({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  State<WindowsDefaultAllView> createState() => _WindowsDefaultAllViewState();
}

class _WindowsDefaultAllViewState extends State<WindowsDefaultAllView> {
  bool _sending = false;

  Future<void> _startDefaultAll() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      if (!DemoBle.enabled) {
        await widget.controller.bleController.bleProcess.sendEngineeringMajor(
          BleConstants.engineeringMajor.defaultConfig,
        );
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: SvgPicture.asset(
                  AssetConstants.engModeDefaultCardIcon,
                  color: ColorConstants.primary,
                ),
              ),
              const SizedBox(width: 18),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    StringConstants.defaultAll,
                    style: StyleConstants.black18w700Style,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    StringConstants.defaultAllScreenSubtitle,
                    style: StyleConstants.textGray14w400Style,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          Divider(color: ColorConstants.borderMedium, height: 1),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SvgPicture.asset(
                      AssetConstants.engModeDefaultAllBaseIcon,
                      width: 380,
                      height: 380,
                    ),
                  ),
                ),
                const SizedBox(width: 80),
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: _RestoreCard(
                        onStart: _sending ? null : _startDefaultAll,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestoreCard extends StatelessWidget {
  const _RestoreCard({required this.onStart});

  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.borderMedium),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                AssetConstants.engModeDefaultAllWarningIcon,
                height: 22,
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    StringConstants.restoreFactoryDefaults,
                    textAlign: TextAlign.center,
                    style: StyleConstants.black16w600Style.copyWith(
                      fontSize: 22,
                    ),
                  ),
                  Text(
                    StringConstants.restoreFactoryDefaultsHint,
                    textAlign: TextAlign.center,
                    style: StyleConstants.textGray14w400Style,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SvgPicture.asset(
                AssetConstants.engModeCheckIcon,
                width: 20,
                height: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  StringConstants.allCustomSettingsRemoved,
                  style: StyleConstants.black16w500Style.copyWith(
                    color: Color(0xFF343943),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 120),
          Divider(color: ColorConstants.borderMedium, height: 1),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: ColorConstants.primary,
                disabledBackgroundColor: ColorConstants.primary.withValues(
                  alpha: 0.5,
                ),
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.play_arrow,
                color: ColorConstants.white,
                size: 28,
              ),
              label: Text(
                StringConstants.startDefaultAll,
                style: StyleConstants.white14w600Style.copyWith(fontSize: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
