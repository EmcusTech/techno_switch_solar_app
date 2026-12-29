import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:Technoswitch/models/event_log_retrieval_handle.dart';
import 'package:Technoswitch/models/log_model.dart';
import 'package:Technoswitch/models/new_event_log_progress.dart';

abstract class ProjectDashboardUiDelegate {
  bool get isMounted;

  BuildContext get uiContext;

  void showSnackBar(String message, {Color? backgroundColor});

  Future<bool?> showDisconnectConfirmDialog();

  Future<bool?> showEventLogRetrievalConfirmDialog();

  void openParsedEventLogScreen(List<LogModel> logs);

  void openNewEventLogValuesScreen(
    ValueNotifier<NewEventLogProgress> progress, {
    String? title,
  });

  void openSavedEventLogHistory({
    required String bleName,
    required String deviceId,
    required Future<EventLogRetrievalHandle?> Function() onRetrieve,
  });

  void openLiveEventLogPane(int paneToken);

  void popScreen();

  void closeModalOverlaysAboveDashboard();

  void showUnexpectedBleDisconnectDialog();

  void dismissRootNavigatorIfCanPop();

  void showConnectingDialog(DiscoveredDevice device);

  void popTopDialogIfMounted();

  Future<bool> showPanelAccessCodeGatewayDialog({
    required VoidCallback onStartValidation,
  });

  Future<void> offerOptionalFullConfigDownload(DiscoveredDevice device);

  Future<DiscoveredDevice?> resolveBootloaderOnConnect(DiscoveredDevice device);

  Future<void> showBluetoothOffDialog();

  void showExportBottomSheet();

  Future<void> showBootloaderModeDialog();

  void showApplySuccessDialog(String message, {String? subtitle});

  void showDownloadSuccessDialog(String message);

  Future<void> runInputSetupDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runInputSetupApply();

  Future<void> runZoneSetupDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runZoneSetupApply({
    Future<void> Function()? onAfterApplySuccess,
  });

  Future<void> runExtOutSetupDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runExtOutSetupApply();

  Future<void> runRelaySetupDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runRelaySetupApply({
    Future<void> Function()? onAfterApplySuccess,
  });

  Future<void> runSounderSetupDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runSounderSetupApply({
    Future<void> Function()? onAfterApplySuccess,
  });

  Future<void> runTestModeDownload({
    required Future<void> Function() onSounderComplete,
    required Future<void> Function() onRelayComplete,
  });

  Future<void> runTestModeApply({
    required Future<void> Function() onSounderComplete,
    required Future<void> Function() onRelayComplete,
    Future<void> Function()? onAfterApplySuccess,
  });

  Future<void> runSystemConfigDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runSystemConfigPreview({
    required Future<void> Function() onPreviewComplete,
    required Future<void> Function() onPreviewFailed,
  });

  Future<void> runSystemConfigApply({
    Future<void> Function()? onAfterApplySuccess,
  });

  void showSystemConfigDiffPane();

  Future<void> runPanelPropertiesDownload({
    required String successMessage,
    required String progressLabel,
    required void Function() markActive,
    required Future<void> Function() start,
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runPanelPropertiesApply({
    required String successMessage,
    required String progressLabel,
    required void Function() markActive,
    required Future<void> Function() start,
    required Future<void> Function() onApplyComplete,
  });

  Future<void> runCompactSetupDownload({
    required String successMessage,
    required String fallbackStatus,
    required void Function() markActive,
    required Future<void> Function() start,
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runCompactSetupApply({
    required String successMessage,
    required String fallbackStatus,
    required void Function() markActive,
    required Future<void> Function() start,
    required Future<void> Function() onApplyComplete,
  });

  Future<void> runAccessCodeSetupDownload({
    required Future<void> Function() onDownloadComplete,
  });

  Future<void> runAccessCodeSetupApply();

  void showDiagnosticStopDialog();

  void showConfigLogBottomSheet();

  void showConfigLogPasswordPopup({
    required VoidCallback onCall,
    bool isExtOut = false,
    bool isInputSetup = false,
    bool isRelaySetup = false,
    bool isZoneSetup = false,
    bool isLBusSetup = false,
    bool isSounderSetup = false,
    bool isServiceDueSetup = false,
    bool isAccessCodeSetup = false,
    bool isPanelInfoSetup = false,
    bool isGeneralModuleSetup = false,
    bool isAdcSetup = false,
    bool isConfigLogBulk = false,
    bool isConfigLogBulkApply = false,
    bool showDetailedConfigLogBulkBleProgressInAccessDialog = true,
    String? mode,
    Future<void> Function()? onDownloadComplete,
    String? downloadSuccessMessage,
    Future<void> Function(BuildContext context)? onAfterApplySuccess,
  });

  void showPasswordPopup({
    required VoidCallback onCall,
    bool isExtOut = false,
    bool isInputSetup = false,
    bool isRelaySetup = false,
    bool isZoneSetup = false,
    bool isLBusSetup = false,
    bool isSounderSetup = false,
    bool isServiceDueSetup = false,
    bool isAccessCodeSetup = false,
    bool isPanelInfoSetup = false,
    bool isGeneralModuleSetup = false,
    bool isAdcSetup = false,
    bool isConfigLogBulk = false,
    bool isConfigLogBulkApply = false,
    bool showDetailedConfigLogBulkBleProgressInAccessDialog = true,
    String? mode,
    Future<void> Function()? onDownloadComplete,
    String? downloadSuccessMessage,
    Future<void> Function(BuildContext context)? onAfterApplySuccess,
  });

  void showLBusSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showSounderSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showSounderAdvancedBottomSheet({
    required ValueNotifier<int> refreshTrigger,
  });

  void showServiceDueSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showAccessCodeSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showPanelDateTimeBottomSheet({
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showPanelInfoSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showGeneralModuleSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showAdcDiagnosticsSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onStop,
  });

  void showModuleSetupBottomSheet({required VoidCallback onDownload});

  void showExtOutBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showInputSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showRelaySetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showZoneSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showWalkTestZoneBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  void showTestModeBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> relayRefreshTrigger,
    required ValueNotifier<int> sounderRefreshTrigger,
  });

  void showRadioSetupBottomSheet({
    required VoidCallback onDownload,
    required VoidCallback onApply,
    required ValueNotifier<int> refreshTrigger,
  });

  Future<void> showWalkTestResultConfirmation();

  Future<void> showRelayTestResultConfirmation();

  Future<void> showSounderTestResultConfirmation();

  Future<void> showFirmwareUpgradeBottomSheet();
}
