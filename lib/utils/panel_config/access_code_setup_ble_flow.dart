import 'dart:async';

import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/panel_config/panel_config_feedback_dialogs.dart';

enum AccessCodeSetupBleFlowMode { download, apply }

Future<void> runAccessCodeSetupDownloadFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onDownloadComplete,
  required void Function(String message) showDownloadSuccess,
}) {
  return _runAccessCodeSetupBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: AccessCodeSetupBleFlowMode.download,
    onDownloadComplete: onDownloadComplete,
    showDownloadSuccess: showDownloadSuccess,
  );
}

Future<void> runAccessCodeSetupApplyFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onApplyComplete,
  required void Function(String message) showApplySuccess,
}) {
  return _runAccessCodeSetupBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: AccessCodeSetupBleFlowMode.apply,
    onApplyComplete: onApplyComplete,
    showApplySuccess: showApplySuccess,
  );
}

Future<void> _runAccessCodeSetupBleFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required AccessCodeSetupBleFlowMode mode,
  Future<void> Function()? onDownloadComplete,
  Future<void> Function()? onApplyComplete,
  void Function(String message)? showDownloadSuccess,
  void Function(String message)? showApplySuccess,
}) async {
  bleProcess.maxOtherPacketsRetriesReached.value = false;

  if (mode == AccessCodeSetupBleFlowMode.download) {
    bleProcess.isAccessCodeSetupFetchDone.value = false;
    bleProcess.isAccessCodeSetupFetchCommandActive.value = true;
    unawaited(bleController.startAccessCodeSetupFetch());
  } else {
    bleProcess.isAccessCodeSetupApplyDone.value = false;
    bleProcess.isAccessCodeSetupApplyCommandActive.value = true;
    unawaited(bleController.startAccessCodeSetupApply());
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return _AccessCodeSetupBleProgressDialog(
        bleProcess: bleProcess,
        mode: mode,
        onSucceeded: () async {
          if (!dialogContext.mounted) return;
          Navigator.of(dialogContext, rootNavigator: true).pop();
          if (!isMounted()) return;

          if (mode == AccessCodeSetupBleFlowMode.download) {
            await onDownloadComplete?.call();
            if (isMounted()) {
              showDownloadSuccess?.call(StringConstants.accessCode);
            }
          } else {
            await onApplyComplete?.call();
            if (isMounted()) {
              showApplySuccess?.call(StringConstants.accessCode);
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
        },
      );
    },
  );
}

class _AccessCodeSetupBleProgressDialog extends StatefulWidget {
  const _AccessCodeSetupBleProgressDialog({
    required this.bleProcess,
    required this.mode,
    required this.onSucceeded,
    required this.onFailed,
  });

  final BleProcess bleProcess;
  final AccessCodeSetupBleFlowMode mode;
  final Future<void> Function() onSucceeded;
  final VoidCallback onFailed;

  @override
  State<_AccessCodeSetupBleProgressDialog> createState() =>
      _AccessCodeSetupBleProgressDialogState();
}

class _AccessCodeSetupBleProgressDialogState
    extends State<_AccessCodeSetupBleProgressDialog> {
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    widget.bleProcess.isAccessCodeSetupFetchDone.addListener(_onFetchDone);
    widget.bleProcess.isAccessCodeSetupApplyDone.addListener(_onApplyDone);
    widget.bleProcess.maxOtherPacketsRetriesReached.addListener(_onFailed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onFetchDone();
      _onApplyDone();
    });
  }

  @override
  void dispose() {
    widget.bleProcess.isAccessCodeSetupFetchDone.removeListener(_onFetchDone);
    widget.bleProcess.isAccessCodeSetupApplyDone.removeListener(_onApplyDone);
    widget.bleProcess.maxOtherPacketsRetriesReached.removeListener(_onFailed);
    super.dispose();
  }

  void _onFetchDone() {
    if (_finished || widget.mode != AccessCodeSetupBleFlowMode.download) {
      return;
    }
    if (!widget.bleProcess.isAccessCodeSetupFetchDone.value) return;
    _finishSucceeded();
  }

  void _onApplyDone() {
    if (_finished || widget.mode != AccessCodeSetupBleFlowMode.apply) return;
    if (!widget.bleProcess.isAccessCodeSetupApplyDone.value) return;
    _finishSucceeded();
  }

  void _onFailed() {
    if (_finished) return;
    if (!widget.bleProcess.maxOtherPacketsRetriesReached.value) return;
    _finished = true;
    widget.onFailed();
  }

  Future<void> _finishSucceeded() async {
    if (_finished) return;
    _finished = true;
    await widget.onSucceeded();
  }

  String _statusText(bool failed, String processDesc) {
    if (failed) {
      return processDesc.isNotEmpty
          ? processDesc
          : StringConstants.deviceNotResponding;
    }
    if (processDesc.isNotEmpty) {
      return processDesc;
    }
    return widget.mode == AccessCodeSetupBleFlowMode.download
        ? '${StringConstants.downloadingAccessCodeOne} 1/8'
        : '${StringConstants.applyingAccessCodeOne} 1/8';
  }

  @override
  Widget build(BuildContext context) {
    final bool failed = widget.bleProcess.maxOtherPacketsRetriesReached.value;

    return PanelConfigProgressDialog(
      failed: failed,
      processDesc: widget.bleProcess.processDesc,
      statusFor: (desc) => _statusText(failed, desc),
      onClose: widget.onFailed,
    );
  }
}
