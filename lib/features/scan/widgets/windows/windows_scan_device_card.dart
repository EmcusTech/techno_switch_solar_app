import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:Technoswitch/features/scan/controllers/scan_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_name_utils.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

class WindowsScanDeviceCard extends StatelessWidget {
  const WindowsScanDeviceCard({
    super.key,
    required this.controller,
    required this.device,
    this.closest = false,
  });

  final ScanController controller;
  final DiscoveredDevice device;
  final bool closest;

  @override
  Widget build(BuildContext context) {
    final label = device.name;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap:
            () => controller.onDeviceSelected(
              device,
              isScanningConnectFlow: true,
            ),
        child: Container(
          decoration: BoxDecoration(
            color: ColorConstants.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  closest ? ColorConstants.primary : ColorConstants.borderLight,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: ColorConstants.blackMaterial.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Text(
                  BleNameUtils.getDisplayPrefixFromBleName(label),
                  style: StyleConstants.textDark14boldStyle,
                ),
                const SizedBox(height: 6),
                SvgPicture.asset(
                  AssetConstants.panelIcon,
                  width: 90,
                  height: 90,
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(
                    BleNameUtils.getDisplayIdFromBleName(label),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: StyleConstants.black14boldStyle,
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
