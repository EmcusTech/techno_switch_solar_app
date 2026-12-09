import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/features/dashboard/bindings/project_dashboard_binding.dart';
import 'package:Technoswitch/features/dashboard/models/project_dashboard_args.dart';
import 'package:Technoswitch/features/dashboard/views/windows/windows_project_dashboard.dart';
import 'package:Technoswitch/features/sites/bindings/site_binding.dart';
import 'package:Technoswitch/features/sites/models/site_args.dart';
import 'package:Technoswitch/features/sites/views/simple_site_creation_screen.dart';
import 'package:Technoswitch/models/site_model.dart';
import 'package:Technoswitch/usb/usb_com_port.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/site_service.dart';
import 'package:Technoswitch/widgets/common/app_notice.dart';
import 'package:Technoswitch/widgets/dialogs/app_confirmation_dialog.dart';
import 'package:Technoswitch/widgets/dialogs/ble_connecting_dialog.dart';

/// Opens [port] and shows the dashboard access-code pane.
///
/// The firmware panel id arrives in the module-id reply, after the access
/// code, so the site is chosen then. The COM name stays on the device id
/// until that reply, and the dashboard keeps it for reconnect.
Future<void> connectUsbFromHome(BuildContext context, UsbComPort port) async {
  final ble = Get.find<BleLogController>();
  final device = port.toDiscoveredDevice();

  try {
    await runWithBleConnectingDialog(
      context: context,
      device: device,
      bleController: ble,
      operation: () => ble.bleManager.connectUsb(port),
    );
  } catch (error) {
    if (context.mounted) {
      showAppNotice(
        context,
        message: 'Could not open ${port.name}. $error',
        backgroundColor: ColorConstants.primary,
      );
    }
    return;
  }

  if (!context.mounted || !ble.bleManager.isUsbLink) return;

  ble.bleProcess.clearSessionAccessCode();
  ProjectDashboardBinding(
    args: ProjectDashboardArgs(
      panelVersionNo: device.id,
      panelName: device.name,
      selectedDevice: device,
      awaitWindowsAccessCode: true,
    ),
  ).dependencies();

  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const WindowsProjectDashboardScreen(),
    ),
  );
}

/// Looks up [panelId] and, when it has no site, asks the user to pick or create one.
///
/// A new panel is stored with device type `usb`. An existing panel keeps its type.
Future<int?> siteIdForUsbPanel(
  BuildContext context, {
  required String panelId,
  required String panelName,
}) async {
  final sites = SiteService();
  final existing = await sites.getPanelByPanelId(panelId);
  final existingSiteId = existing?.siteId;
  if (existingSiteId != null) return existingSiteId;
  if (!context.mounted) return null;

  final allSites = await sites.getAllSites();
  if (!context.mounted) return null;
  if (allSites.isEmpty) {
    final shouldCreate = await showAppConfirmationDialog<bool>(
      context: context,
      message: UiStrings.panelNotAssociatedCreateSiteMessage,
      confirmLabel: UiStrings.createButton,
      confirmValue: true,
      cancelValue: false,
      icon: const Icon(Icons.domain_add, color: ColorConstants.primary, size: 48),
    );
    if (shouldCreate != true || !context.mounted) return null;
    return _createSite(context, panelId: panelId, panelName: panelName);
  }

  SiteModel? selected;
  final action = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (_, setState) {
          return AppConfirmationDialog<String>(
            message: StringConstants.selectASite,
            confirmLabel: StringConstants.continueLabel,
            confirmValue: 'select',
            cancelValue: 'cancel',
            confirmEnabled: selected != null,
            extra: DropdownButtonFormField<int>(
              isExpanded: true,
              value: selected?.id,
              hint: const Text(StringConstants.selectASite),
              items:
                  allSites
                      .where((site) => site.id != null)
                      .map(
                        (site) => DropdownMenuItem<int>(
                          value: site.id,
                          child: Text(site.siteName),
                        ),
                      )
                      .toList(),
              onChanged: (id) {
                SiteModel? match;
                for (final site in allSites) {
                  if (site.id == id) match = site;
                }
                setState(() => selected = match);
              },
            ),
            secondaryLabel: UiStrings.createButton,
            secondaryValue: 'create',
            icon: const Icon(
              Icons.location_city,
              color: ColorConstants.primary,
              size: 48,
            ),
          );
        },
      );
    },
  );

  if (!context.mounted) return null;
  if (action == 'select') {
    final siteId = selected?.id;
    if (siteId == null) return null;
    await sites.assignPanelToSite(
      panelId,
      siteId,
      panelName: existing == null ? panelName : null,
      linkType: existing == null ? 'usb' : null,
    );
    return siteId;
  }
  if (action == 'create') {
    return _createSite(context, panelId: panelId, panelName: panelName);
  }
  return null;
}

Future<int?> _createSite(
  BuildContext context, {
  required String panelId,
  required String panelName,
}) {
  SimpleSiteCreationBinding(
    args: SimpleSiteCreationArgs(
      retrievedLogs: const [],
      panelName: panelName,
      panelVersionNo: '',
      panelId: panelId,
      linkType: 'usb',
      returnCreatedSiteId: true,
    ),
  ).dependencies();
  return Navigator.of(context).push<int?>(
    MaterialPageRoute<int?>(builder: (_) => const SimpleSiteCreationScreen()),
  );
}
