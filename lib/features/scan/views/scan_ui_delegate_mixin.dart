import 'dart:io';

import 'package:Technoswitch/features/dashboard/views/windows/windows_project_dashboard.dart';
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
import 'package:Technoswitch/features/scan/models/scan_type.dart';
import 'package:Technoswitch/features/scan/views/scanned_screen.dart';
import 'package:Technoswitch/features/scan/views/scanning_screen.dart';
import 'package:Technoswitch/features/sites/bindings/site_binding.dart';
import 'package:Technoswitch/features/sites/models/site_args.dart';
import 'package:Technoswitch/features/sites/views/simple_site_creation_screen.dart';
import 'package:Technoswitch/features/sites/widgets/connect_site_dropdown.dart';
import 'package:Technoswitch/models/site_model.dart';
import 'package:Technoswitch/utils/panel_config/post_connect_bulk_download_offer.dart'
    as post_connect_offer;
import 'package:Technoswitch/utils/app/app_services.dart';
import 'package:Technoswitch/utils/app/app_state.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:Technoswitch/widgets/dialogs/app_confirmation_dialog.dart';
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
    if (Platform.isWindows) {
      _showWindowsBluetoothOffDialog();
      return;
    }
    showAppConfirmationDialog<bool>(
      context: uiContext,
      message:
          StringConstants
              .bluetoothIsOffPleaseEnableBluetoothToContinueScanning,
      confirmLabel: StringConstants.ok,
      confirmValue: true,
      cancelValue: true,
      icon: const Icon(
        Icons.bluetooth_disabled,
        color: ColorConstants.primary,
        size: 48,
      ),
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        Navigator.of(uiContext).pop();
      }
    });
  }

  void _showWindowsBluetoothOffDialog() {
    showAppConfirmationDialog<bool>(
      context: uiContext,
      message: StringConstants.bluetoothIsOffTurnItOnToContinueScanning,
      confirmLabel: StringConstants.turnOnBluetooth,
      confirmValue: true,
      cancelValue: false,
      icon: const Icon(
        Icons.bluetooth_disabled,
        color: ColorConstants.primary,
        size: 48,
      ),
    ).then((confirmed) async {
      if (!mounted) return;
      if (confirmed == false) {
        Navigator.of(uiContext).pop();
        return;
      }
      if (confirmed != true) return;
      final turnedOn = await scanController.bluetoothService.turnRadioOn();
      if (!mounted) return;
      if (turnedOn) {
        await scanController.startScanning(ScanType.bluetooth);
        return;
      }
      _showWindowsBluetoothOffDialog();
    });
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
      final shouldCreate = await showAppConfirmationDialog<bool>(
        context: uiContext,
        message: UiStrings.panelNotAssociatedCreateSiteMessage,
        confirmLabel: UiStrings.createButton,
        confirmValue: true,
        cancelValue: false,
        icon: const Icon(
          Icons.domain_add,
          color: ColorConstants.primary,
          size: 48,
        ),
      );

      if (shouldCreate != true) {
        _bleManager.disconnectConnectedDevice();
        return null;
      }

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
            return AppConfirmationDialog<String>(
              message: StringConstants.selectASite,
              confirmLabel: StringConstants.continueLabel,
              confirmValue: 'select',
              cancelValue: 'cancel',
              confirmEnabled: selected != null,
              extra: ConnectSiteDropdown(
                sites: sites,
                selectedId: selected?.id,
                onChanged: (site) => setState(() => selected = site),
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

    if (action == 'select') return selected?.id;
    if (action == 'create') {
      return openSimpleSiteCreationForSitePicker(
        panelId: panelId,
        panelName: panelName,
      );
    }

    _bleManager.disconnectConnectedDevice();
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
