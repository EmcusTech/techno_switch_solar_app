import 'dart:io';

import 'package:Technoswitch/features/dashboard/views/windows/windows_project_dashboard.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:Technoswitch/ble/ble_manager.dart';
import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/features/dashboard/bindings/project_dashboard_binding.dart';
import 'package:Technoswitch/features/dashboard/models/project_dashboard_args.dart';
import 'package:Technoswitch/features/dashboard/views/project_dashboard.dart';
import 'package:Technoswitch/features/logs/bindings/log_binding.dart';
import 'package:Technoswitch/features/logs/models/log_flow_args.dart';
import 'package:Technoswitch/features/logs/views/event_log_screen.dart';
import 'package:Technoswitch/features/logs/views/log_retrieval_loading_screen.dart';
import 'package:Technoswitch/features/scan/bindings/scan_binding.dart';
import 'package:Technoswitch/features/scan/controllers/scan_controller.dart';
import 'package:Technoswitch/features/scan/controllers/scan_ui_delegate.dart';
import 'package:Technoswitch/widgets/common/app_notice.dart';
import 'package:Technoswitch/features/scan/models/scan_flow_args.dart';
import 'package:Technoswitch/features/scan/views/scanned_screen.dart';
import 'package:Technoswitch/features/scan/views/scanning_screen.dart';
import 'package:Technoswitch/features/sites/bindings/site_binding.dart';
import 'package:Technoswitch/features/sites/models/site_args.dart';
import 'package:Technoswitch/features/sites/views/simple_site_creation_screen.dart';
import 'package:Technoswitch/models/site_model.dart';
import 'package:Technoswitch/utils/panel_config/post_connect_bulk_download_offer.dart'
    as post_connect_offer;
import 'package:Technoswitch/utils/app/app_services.dart';
import 'package:Technoswitch/utils/app/app_state.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:Technoswitch/widgets/dialogs/connect_flow_dialog_frame.dart';
import 'package:Technoswitch/widgets/dialogs/panel_access_code_dialog.dart'
    as panel_access_dialog;

mixin ScanUiDelegateMixin<T extends StatefulWidget> on State<T>
    implements ScanUiDelegate {
  ScanController get scanController;

  BleManager get _bleManager => Get.find<BleManager>();

  @override
  bool get isMounted => mounted;

  @override
  BuildContext get uiContext => context;

  @override
  void showSnackBar(String message) {
    if (!mounted) return;
    showAppNotice(uiContext, message: message);
  }

  @override
  void popScreen() {
    if (!mounted) return;
    Navigator.of(uiContext).pop();
  }

  @override
  void popWithResult(bool result) {
    if (!mounted) return;
    Navigator.of(uiContext, rootNavigator: true).pop(result);
  }

  @override
  void showBluetoothOffDialog() {
    if (!mounted) return;
    showDialog(
      context: uiContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ColorConstants.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: ColorConstants.errorIconBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.bluetooth_disabled,
                      size: 32,
                      color: ColorConstants.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  StringConstants.turnOnBluetooth,
                  style: StyleConstants.textDark20w700Style,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  StringConstants
                      .bluetoothIsOffPleaseEnableBluetoothToContinueScanning,
                  style: StyleConstants.textMuted14w400Style,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorConstants.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.5),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      Navigator.of(uiContext).pop();
                    },
                    child: Text(
                      StringConstants.ok,
                      style: StyleConstants.white14w600Style,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Future<void> showWrongPanelTypeDialog({
    required String expected,
    required String received,
  }) {
    return showDialog<void>(
      context: uiContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ColorConstants.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: ColorConstants.errorIconBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.error_outline,
                      size: 32,
                      color: ColorConstants.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  StringConstants.wrongPanelType,
                  style: StyleConstants.textDark20w700Style,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'This device does not match the panel type you selected ($expected). '
                  'The connected panel reported: $received.',
                  style: StyleConstants.textMuted14w400Style,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorConstants.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.5),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(
                      StringConstants.ok,
                      style: StyleConstants.white14w600Style,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Future<int?> promptUserToPickOrCreateSite({
    required List<SiteModel> sites,
    required String panelId,
    required String panelName,
  }) async {
    if (!mounted) return null;

    if (sites.isEmpty) {
      final shouldCreate = await showDialog<bool>(
        context: uiContext,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: connectFlowDialogFrame(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ColorConstants.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment:
                      connectFlowDialogIsFixedSize
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                  mainAxisSize:
                      connectFlowDialogIsFixedSize
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                  children: [
                    SizedBox(height: 24),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: ColorConstants.errorIconBackground,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.domain_add,
                          size: 32,
                          color: ColorConstants.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Text(
                      StringConstants.createASite,
                      style: StyleConstants.textDark20w700Style,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      UiStrings.panelNotAssociatedCreateSiteMessage,
                      style: StyleConstants.textMuted14w400Style,
                      textAlign: TextAlign.center,
                    ),
                    Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              side: const BorderSide(
                                color: ColorConstants.primary,
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(dialogContext).pop(false);
                              _bleManager.disconnectConnectedDevice();
                            },
                            child: Padding(
                              padding: EdgeInsets.all(
                                Platform.isWindows ? 12.0 : 4.0,
                              ),
                              child: Text(
                                StringConstants.cancel,
                                style: StyleConstants.primary14w600Style,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorConstants.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(dialogContext).pop(true);
                            },
                            child: Padding(
                              padding: EdgeInsets.all(
                                Platform.isWindows ? 12.0 : 4.0,
                              ),
                              child: Text(
                                UiStrings.createButton,
                                style: StyleConstants.white14w600Style,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

      if (shouldCreate != true) return null;

      return openSimpleSiteCreationForSitePicker(
        panelId: panelId,
        panelName: panelName,
      );
    }

    SiteModel? selected;
    final action = await showDialog<String>(
      context: uiContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (_, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: connectFlowDialogFrame(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: ColorConstants.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    mainAxisSize:
                        connectFlowDialogIsFixedSize
                            ? MainAxisSize.max
                            : MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: ColorConstants.errorIconBackground,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.location_city,
                            size: 32,
                            color: ColorConstants.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        StringConstants.selectASite,
                        style: StyleConstants.textDark20w700Style,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: _ConnectSiteDropdown(
                          sites: sites,
                          selectedId: selected?.id,
                          onChanged: (site) => setState(() => selected = site),
                        ),
                      ),
                      // if (connectFlowDialogIsFixedSize) const Spacer(),
                      // if (!connectFlowDialogIsFixedSize)
                      //   const SizedBox(height: 20),
                      Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ColorConstants.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed:
                                  selected == null
                                      ? null
                                      : () => Navigator.of(
                                        dialogContext,
                                      ).pop('select'),
                              child: Text(
                                StringConstants.disabled,
                                style: StyleConstants.white14w600Style,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.of(dialogContext).pop('cancel');
                                    _bleManager.disconnectConnectedDevice();
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12.0,
                                    ),
                                    child: Text(
                                      StringConstants.cancel,
                                      style:
                                          StyleConstants.textMuted14w500Style,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    side: const BorderSide(
                                      color: ColorConstants.primary,
                                      width: 1.5,
                                    ),
                                    backgroundColor: ColorConstants.primary
                                        .withOpacity(0.04),
                                  ),
                                  onPressed:
                                      () => Navigator.of(
                                        dialogContext,
                                      ).pop('create'),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12.0,
                                    ),
                                    child: Text(
                                      UiStrings.createButton,
                                      style: StyleConstants.primary14w600Style,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (action == 'select') return selected?.id;
    if (action == 'create') {
      return openSimpleSiteCreationForSitePicker(
        panelId: panelId,
        panelName: panelName,
      );
    }

    return null;
  }

  @override
  Future<int?> openSimpleSiteCreationForSitePicker({
    required String panelId,
    required String panelName,
  }) {
    SimpleSiteCreationBinding(
      args: SimpleSiteCreationArgs(
        retrievedLogs: const [],
        panelName: panelName,
        panelVersionNo: '',
        panelId: panelId,
        returnCreatedSiteId: true,
      ),
    ).dependencies();
    return Navigator.of(uiContext).push<int?>(
      MaterialPageRoute(builder: (_) => const SimpleSiteCreationScreen()),
    );
  }

  @override
  void replaceWithScannedScreen() {
    Navigator.of(
      uiContext,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const ScannedScreen()));
  }

  @override
  Future<bool?> pushScannedScreen() {
    return Navigator.of(
      uiContext,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ScannedScreen()));
  }

  @override
  Future<void> openScanAgain({required ScanFlowArgs scanningArgs}) async {
    if (AppServices.isConnected) {
      await AppServices.disconnect();
    }
    AppState.reset();

    if (!mounted) return;
    ScanBinding(args: scanningArgs).dependencies();
    Navigator.of(uiContext).pushReplacement(
      MaterialPageRoute(builder: (_) => const ScanningScreen()),
    );
  }

  @override
  void navigateToProjectDashboard({required ProjectDashboardArgs args}) {
    ProjectDashboardBinding(args: args).dependencies();
    Navigator.of(uiContext, rootNavigator: true).pushReplacement(
      MaterialPageRoute(
        builder:
            (_) =>
                Platform.isWindows
                    ? const WindowsProjectDashboardScreen()
                    : const ProjectDashboardScreen(),
      ),
    );
  }

  @override
  void navigateToEventLog({required LogFlowArgs args}) {
    LogBinding(args: args).dependencies();
    Navigator.of(uiContext, rootNavigator: true).pushReplacement(
      MaterialPageRoute(builder: (_) => const EventLogScreen()),
    );
  }

  @override
  void navigateToLogRetrievalLoading({required LogFlowArgs args}) {
    LogBinding(args: args).dependencies();
    Navigator.of(uiContext).push(
      MaterialPageRoute(builder: (_) => const LogRetrievalLoadingScreen()),
    );
  }

  @override
  Future<bool> showPanelAccessCodeGatewayDialog({
    required Future<void> Function() onStartValidation,
  }) {
    return panel_access_dialog.showPanelAccessCodeGatewayDialog(
      context: uiContext,
      onStartValidation: onStartValidation,
    );
  }

  @override
  Future<bool> showPanelAccessCodeLogRetrievalSheet({
    required DiscoveredDevice device,
    bool? isLiveEvent,
    required Future<void> Function() onStartValidation,
  }) {
    return panel_access_dialog.showPanelAccessCodeLogRetrievalSheet(
      context: uiContext,
      device: device,
      isLiveEvent: isLiveEvent,
      onStartValidation: onStartValidation,
    );
  }

  @override
  Future<void> offerOptionalFullConfigDownloadAfterConnect({
    required DiscoveredDevice device,
    required bool panelHadNoSiteBeforeConnect,
  }) {
    return post_connect_offer.offerOptionalFullConfigDownloadAfterConnect(
      context: uiContext,
      isMounted: () => mounted,
      device: device,
      awaitDownloadIfAccepted: true,
      showConfigLogCompareAfterDownload: true,
      panelHadNoSiteBeforeConnect: panelHadNoSiteBeforeConnect,
    );
  }

  @override
  void showConnectingDialog(
    DiscoveredDevice device, {
    VoidCallback? onPauseAnimations,
    VoidCallback? onResumeAnimations,
    bool isScanningConnectFlow = false,
  }) {
    final bleController = Get.find<BleLogController>();
    final connectionNotifier = bleController.bleManager.isConnectedNotifier;
    final handshakeCompleteNotifier =
        bleController.bleManager.handshakeCompleteNotifier;
    final maxRetriesNotifier =
        bleController.bleManager.maxBleConnectionRetriesReached;
    final networkCommFailureNotifier =
        bleController.bleProcess.communicationFailureMessage;
    final maxOtherPacketsRetriesNotifier =
        bleController.bleProcess.maxOtherPacketsRetriesReached;

    bool hasNavigated = false;

    final mergedListenable = Listenable.merge([
      connectionNotifier,
      handshakeCompleteNotifier,
      maxRetriesNotifier,
      networkCommFailureNotifier,
      maxOtherPacketsRetriesNotifier,
    ]);

    showDialog<bool>(
      context: uiContext,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogContext) {
        return ListenableBuilder(
          listenable: mergedListenable,
          builder: (_, __) {
            final isConnected = connectionNotifier.value;
            final handshakeComplete = handshakeCompleteNotifier.value;
            final maxRetries = maxRetriesNotifier.value;
            final networkCommMessage = networkCommFailureNotifier.value;
            final showNetworkCommError =
                networkCommMessage != null && networkCommMessage.isNotEmpty;
            final showConnectionError = maxRetries || showNetworkCommError;

            if (isScanningConnectFlow &&
                isConnected &&
                !scanController.bleConnectPauseApplied) {
              scanController.bleConnectPauseApplied = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                onPauseAnimations?.call();
              });
            }

            if (handshakeComplete &&
                !hasNavigated &&
                !maxRetries &&
                !showNetworkCommError) {
              hasNavigated = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!dialogContext.mounted) return;

                Navigator.of(dialogContext, rootNavigator: true).pop(true);

                await Future.delayed(const Duration(milliseconds: 150));

                if (!mounted) return;

                await scanController.handlePostConnectRouting(
                  device: device,
                  onResumeAnimations: onResumeAnimations,
                  resolveBootloader: true,
                );
              });
            }

            final retryHint =
                isScanningConnectFlow
                    ? StringConstants.pleaseScanAgainAndReconnect
                    : StringConstants.pleaseScanAgainAndConnectToTheDevice;

            final preparingMessage =
                isScanningConnectFlow
                    ? StringConstants.preparingDashboard
                    : StringConstants.preparingToNavigate;

            String connectionTitle;
            if (showNetworkCommError) {
              connectionTitle = StringConstants.connectionProblem;
            } else if (maxRetries) {
              connectionTitle = StringConstants.maxConnectionRetriesReached;
            } else if (handshakeComplete) {
              connectionTitle = 'Device Connected!';
            } else if (isConnected) {
              connectionTitle =
                  isScanningConnectFlow
                      ? 'Device Connected!'
                      : 'Establishing secure connection...';
            } else {
              connectionTitle = StringConstants.establishingSecureConnection;
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: connectFlowDialogFrame(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: ColorConstants.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment:
                        connectFlowDialogIsFixedSize
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                    mainAxisSize:
                        connectFlowDialogIsFixedSize
                            ? MainAxisSize.max
                            : MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color:
                              handshakeComplete && !showConnectionError
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : ColorConstants.errorIconBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child:
                              handshakeComplete && !showConnectionError
                                  ? const Icon(
                                    Icons.check_circle,
                                    size: 32,
                                    color: Colors.green,
                                  )
                                  : showNetworkCommError
                                  ? const Icon(
                                    Icons.error_outline,
                                    size: 32,
                                    color: ColorConstants.primary,
                                  )
                                  : Lottie.asset(
                                    AssetConstants.bleConnectingJson,
                                    animate: !showConnectionError,
                                  ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        connectionTitle,
                        style: StyleConstants.textDark20w700Style,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        maxRetries
                            ? retryHint
                            : showNetworkCommError
                            ? networkCommMessage
                            : handshakeComplete
                            ? preparingMessage
                            : isConnected
                            ? StringConstants.encryptingAndAuthenticating
                            : 'Please wait while we connect to ${device.name}',
                        style: StyleConstants.textMuted14w400Style,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      if (showConnectionError)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorConstants.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24.5),
                              ),
                            ),
                            onPressed: () {
                              if (showNetworkCommError) {
                                bleController.bleProcess
                                    .clearCommunicationFailure();
                              }
                              if (isScanningConnectFlow) {
                                scanController.bleConnectPauseApplied = false;
                                onResumeAnimations?.call();
                              }
                              Navigator.of(
                                dialogContext,
                                rootNavigator: true,
                              ).pop();
                            },
                            child: Text(
                              StringConstants.ok,
                              style: StyleConstants.white14w600Style,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ConnectSiteDropdown extends StatefulWidget {
  const _ConnectSiteDropdown({
    required this.sites,
    required this.selectedId,
    required this.onChanged,
  });

  final List<SiteModel> sites;
  final int? selectedId;
  final ValueChanged<SiteModel> onChanged;

  @override
  State<_ConnectSiteDropdown> createState() => _ConnectSiteDropdownState();
}

class _ConnectSiteDropdownState extends State<_ConnectSiteDropdown> {
  final TextEditingController _searchController = TextEditingController();

  bool get _enableSearch => widget.sites.length > 8;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectable = widget.sites
        .where((site) => site.id != null)
        .toList(growable: false);
    final valueStyle = StyleConstants.textDark14w500Style;

    return SizedBox(
      height: 42,
      child: DropdownButtonFormField2<int>(
        isExpanded: true,
        value: widget.selectedId,
        hint: Text(
          StringConstants.selectASite,
          overflow: TextOverflow.ellipsis,
          style: StyleConstants.textMuted14w400Style,
        ),
        items:
            selectable
                .map(
                  (site) => DropdownMenuItem<int>(
                    value: site.id,
                    child: Text(
                      site.siteName,
                      overflow: TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                  ),
                )
                .toList(),
        onChanged: (id) {
          if (id == null) return;
          for (final site in selectable) {
            if (site.id == id) {
              widget.onChanged(site);
              return;
            }
          }
        },
        buttonStyleData: ButtonStyleData(
          height: 48,
          padding: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: ColorConstants.surfaceLight,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        iconStyleData: const IconStyleData(
          icon: Padding(
            padding: EdgeInsets.only(right: 8.0),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: ColorConstants.primary,
            ),
          ),
          iconSize: 22,
        ),
        dropdownStyleData: DropdownStyleData(
          maxHeight: 200,
          decoration: BoxDecoration(
            color: ColorConstants.white,
            borderRadius: BorderRadius.circular(4),
          ),
          elevation: 4,
          isOverButton: false,
          useSafeArea: true,
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 14),
        ),
        dropdownSearchData:
            _enableSearch
                ? DropdownSearchData(
                  searchController: _searchController,
                  searchInnerWidgetHeight: 60,
                  searchInnerWidget: Container(
                    height: 60,
                    padding: const EdgeInsets.all(8),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: StringConstants.search,
                        hintStyle: StyleConstants.black14w400Style.copyWith(
                          color: Colors.grey,
                        ),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(
                            color: ColorConstants.borderLight,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(
                            color: ColorConstants.primary,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  searchMatchFn: (item, searchValue) {
                    final query = searchValue.toLowerCase();
                    for (final site in selectable) {
                      if (site.id == item.value) {
                        return site.siteName.toLowerCase().contains(query);
                      }
                    }
                    return false;
                  },
                )
                : null,
        onMenuStateChange: (isOpen) {
          if (!isOpen) _searchController.clear();
        },
        decoration: InputDecoration(
          filled: true,
          fillColor: ColorConstants.surfaceLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 0,
            vertical: 12,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(
              color: ColorConstants.borderLight,
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(
              color: ColorConstants.primary,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}
