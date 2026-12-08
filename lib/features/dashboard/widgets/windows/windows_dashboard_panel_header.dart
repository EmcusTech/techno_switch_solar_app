import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/dashboard_panel_header.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_name_utils.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

class WindowsDashboardPanelHeader extends StatelessWidget {
  const WindowsDashboardPanelHeader({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SvgPicture.asset(AssetConstants.panelIcon, height: 84, width: 84),
        const SizedBox(width: 14),
        Flexible(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<String>(
                valueListenable: controller.selectedDemoPanelName,
                builder: (context, selectedName, _) {
                  final title =
                      selectedName == 'Panel 1'
                          ? BleNameUtils.getDisplayPrefixFromBleName(
                            controller.panelName,
                          )
                          : selectedName;
                  return Row(
                    children: [
                      Text(
                        title,
                        style: StyleConstants.black16w700Style,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      DashboardSessionAccessLevelLabel(controller: controller),
                    ],
                  );
                },
              ),
              Text(
                BleNameUtils.getDisplayIdFromBleName(controller.panelName),
                style: StyleConstants.textDisabled14w500Style,
                maxLines: 1,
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
