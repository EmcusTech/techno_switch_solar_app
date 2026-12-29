import 'dart:async';

import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/panel_config/panel_config_feedback_dialogs.dart';

enum SystemConfigBleFlowMode { download, preview, apply }

Future<void> runSystemConfigPreviewFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onPreviewComplete,
  required Future<void> Function() onPreviewFailed,
}) {
  return _runSystemConfigBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: SystemConfigBleFlowMode.preview,
    onDownloadComplete: onPreviewComplete,
    onFailure: onPreviewFailed,
  );
}

Future<void> runSystemConfigDownloadFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onDownloadComplete,
  required void Function(String message) showDownloadSuccess,
}) {
  return _runSystemConfigBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: SystemConfigBleFlowMode.download,
    onDownloadComplete: onDownloadComplete,
    showDownloadSuccess: showDownloadSuccess,
  );
}

Future<void> runSystemConfigApplyFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onApplyComplete,
  required void Function(String message) showApplySuccess,
}) {
  return _runSystemConfigBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: SystemConfigBleFlowMode.apply,
    onApplyComplete: onApplyComplete,
    showApplySuccess: showApplySuccess,
  );
}

Future<void> _runSystemConfigBleFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required SystemConfigBleFlowMode mode,
  Future<void> Function()? onDownloadComplete,
  void Function(String message)? showDownloadSuccess,
  Future<void> Function()? onApplyComplete,
  void Function(String message)? showApplySuccess,
  Future<void> Function()? onFailure,
}) async {
  bleProcess.maxOtherPacketsRetriesReached.value = false;

  if (mode != SystemConfigBleFlowMode.apply) {
    bleProcess.isSystemConfigFetchDone.value = false;
    bleProcess.isSystemConfigFetchCommandActive.value = true;
    unawaited(
      bleController
          .startSystemConfigFetch(
            previewOnly: mode == SystemConfigBleFlowMode.preview,
          )
          .catchError((Object error) {
            bleProcess.processDesc.value = error.toString();
            bleProcess.maxOtherPacketsRetriesReached.value = true;
          }),
    );
  } else {
    bleProcess.isSystemConfigApplyDone.value = false;
    bleProcess.isSystemConfigApplyCommandActive.value = true;
    unawaited(bleController.startSystemConfigApply());
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return _SystemConfigBleProgressDialog(
        bleProcess: bleProcess,
        mode: mode,
        onSucceeded: () async {
          if (!dialogContext.mounted) return;
          Navigator.of(dialogContext, rootNavigator: true).pop();
          if (!isMounted()) return;

          if (mode != SystemConfigBleFlowMode.apply) {
            await onDownloadComplete?.call();
            if (mode == SystemConfigBleFlowMode.download && isMounted()) {
              showDownloadSuccess?.call(StringConstants.configuration);
            }
          } else {
            await onApplyComplete?.call();
            if (isMounted()) {
              showApplySuccess?.call(StringConstants.configuration);
            }
          }
        },
        onFailed: () {
          dismissPanelConfigProgressOnFailure(
            dialogContext: dialogContext,
            hostContext: context,
            isHostMounted: isMounted,
            bleProcess: bleProcess,
          );
          final failure = onFailure;
          if (failure != null) unawaited(failure());
        },
      );
    },
  );
}

class _SystemConfigBleProgressDialog extends StatefulWidget {
  const _SystemConfigBleProgressDialog({
    required this.bleProcess,
    required this.mode,
    required this.onSucceeded,
    required this.onFailed,
  });

  final BleProcess bleProcess;
  final SystemConfigBleFlowMode mode;
  final Future<void> Function() onSucceeded;
  final VoidCallback onFailed;

  @override
  State<_SystemConfigBleProgressDialog> createState() =>
      _SystemConfigBleProgressDialogState();
}

class _SystemConfigBleProgressDialogState
    extends State<_SystemConfigBleProgressDialog> {
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    widget.bleProcess.isSystemConfigFetchDone.addListener(_onFetchDone);
    widget.bleProcess.isSystemConfigApplyDone.addListener(_onApplyDone);
    widget.bleProcess.maxOtherPacketsRetriesReached.addListener(_onFailed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onFetchDone();
      _onApplyDone();
    });
  }

  @override
  void dispose() {
    widget.bleProcess.isSystemConfigFetchDone.removeListener(_onFetchDone);
    widget.bleProcess.isSystemConfigApplyDone.removeListener(_onApplyDone);
    widget.bleProcess.maxOtherPacketsRetriesReached.removeListener(_onFailed);
    super.dispose();
  }

  void _onFetchDone() {
    if (_finished || widget.mode == SystemConfigBleFlowMode.apply) return;
    if (!widget.bleProcess.isSystemConfigFetchDone.value) return;
    _finishSucceeded();
  }

  void _onApplyDone() {
    if (_finished || widget.mode != SystemConfigBleFlowMode.apply) return;
    if (!widget.bleProcess.isSystemConfigApplyDone.value) return;
    _finishSucceeded();
  }

  void _onFailed() {
    if (!mounted || _finished) return;
    if (!widget.bleProcess.maxOtherPacketsRetriesReached.value) return;
    final String message = widget.bleProcess.processDesc.value;
    if (widget.mode == SystemConfigBleFlowMode.preview ||
        message == StringConstants.ctrlAccessDenied ||
        isOtherLinkTransferMessage(message)) {
      _finished = true;
      widget.onFailed();
      return;
    }
    setState(() {});
  }

  Future<void> _finishSucceeded() async {
    if (_finished) return;
    _finished = true;
    await widget.onSucceeded();
  }

  String _statusText(String processDesc) {
    if (processDesc.isNotEmpty) return processDesc;
    return widget.mode != SystemConfigBleFlowMode.apply
        ? StringConstants.downloadingSystemConfig
        : StringConstants.applyingSystemConfig;
  }

  @override
  Widget build(BuildContext context) {
    final bool failed = widget.bleProcess.maxOtherPacketsRetriesReached.value;

    return PanelConfigProgressDialog(
      failed: failed,
      processDesc: widget.bleProcess.processDesc,
      statusFor: _statusText,
      onClose: widget.onFailed,
    );
  }
}
