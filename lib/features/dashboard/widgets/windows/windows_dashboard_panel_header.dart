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
                  return ValueListenableBuilder<String>(
                    valueListenable:
                        controller.bleController.bleProcess.receivedPanelId,
                    builder: (context, panelId, _) {
                      final reportedName =
                          controller
                              .bleController
                              .bleProcess
                              .receivedPanelName
                              .value
                              .trim();
                      final usbIdentity =
                          controller.usbPortName != null &&
                          panelId.trim().isNotEmpty;
                      final retainedUsbPanelId = controller.adoptedUsbPanelId;
                      final title =
                          selectedName == 'Panel 1'
                              ? (usbIdentity && reportedName.isNotEmpty
                                  ? reportedName
                                  : BleNameUtils.getDisplayPrefixFromBleName(
                                    controller.panelName,
                                  ))
                              : selectedName;
                      final idLine =
                          usbIdentity
                              ? panelId.trim()
                              : retainedUsbPanelId ??
                                  BleNameUtils.getDisplayIdFromBleName(
                                    controller.panelName,
                                  );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: StyleConstants.black16w700Style,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DashboardSessionAccessLevelLabel(
                                controller: controller,
                              ),
                            ],
                          ),
                          Text(
                            idLine,
                            style: StyleConstants.textDisabled14w500Style,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      );
                    },
                  );
                },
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
