import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_name_utils.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

class DashboardPanelHeader extends StatelessWidget {
  const DashboardPanelHeader({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SvgPicture.asset(AssetConstants.panelIcon, height: 84, width: 84),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      BleNameUtils.getDisplayPrefixFromBleName(
                        controller.panelName,
                      ),
                      style: StyleConstants.black16w700Style,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Spacer(),
                  DashboardSessionAccessLevelLabel(controller: controller),
                ],
              ),
              Text(
                BleNameUtils.getDisplayIdFromBleName(controller.panelName),
                style: StyleConstants.textDisabled14w500Style,
                overflow: TextOverflow.ellipsis,
              ),
              ValueListenableBuilder<bool>(
                valueListenable: controller.ble.isConnectedNotifier,
                builder: (context, isConnected, child) {
                  if (isConnected) {
                    return Text(
                      StringConstants.connected,
                      style: StyleConstants.success14w500Style,
                    );
                  }
                  return Row(
                    children: [
                      Text(
                        StringConstants.disconnected,
                        style: StyleConstants.primary14w500Style,
                      ),
                      const SizedBox(width: 12),
                      DashboardPanelConnectButton(controller: controller),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DashboardPanelConnectButton extends StatelessWidget {
  const DashboardPanelConnectButton({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProjectDashboardController>(
      builder: (c) {
        if (c.isConnecting) {
          return const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(ColorConstants.primary),
            ),
          );
        }
        return GestureDetector(
          onTap: controller.connectToDeviceByName,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: ColorConstants.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('Connect', style: StyleConstants.white12w600Style),
          ),
        );
      },
    );
  }
}

class DashboardSessionAccessLevelLabel extends StatelessWidget {
  const DashboardSessionAccessLevelLabel({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.ble.isConnectedNotifier,
      builder: (context, isConnected, _) {
        if (!isConnected) return const SizedBox.shrink();
        return ValueListenableBuilder<int>(
          valueListenable:
              controller.bleController.bleProcess.sessionAccessLevel,
          builder: (context, level, _) {
            if (level == BleConstants.accessKeyLevel.level2) {
              return const _AccessLevelCard(
                label: StringConstants.dashboardLevel2,
                borderColor: ColorConstants.accessLevel2Border,
                fillColor: ColorConstants.accessLevel2Fill,
              );
            }
            if (level == BleConstants.accessKeyLevel.level3) {
              return const _AccessLevelCard(
                label: StringConstants.dashboardLevel3,
                borderColor: ColorConstants.accessLevel3Border,
                fillColor: ColorConstants.accessLevel3Fill,
              );
            }
            return const SizedBox.shrink();
          },
        );
      },
    );
  }
}

class _AccessLevelCard extends StatelessWidget {
  const _AccessLevelCard({
    required this.label,
    required this.borderColor,
    required this.fillColor,
  });

  final String label;
  final Color borderColor;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: fillColor,
        border: Border.all(color: borderColor, width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Text(
          label,
          style: StyleConstants.textDark14w600Style.copyWith(
            color: borderColor,
          ),
        ),
      ),
    );
  }
}
