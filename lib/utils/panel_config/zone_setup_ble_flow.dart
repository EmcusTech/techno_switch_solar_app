import 'dart:async';

import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/panel_config/panel_config_feedback_dialogs.dart';

enum ZoneSetupBleFlowMode { download, apply }

Future<void> runZoneSetupDownloadFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onDownloadComplete,
  required void Function(String message) showDownloadSuccess,
}) {
  return _runZoneSetupBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: ZoneSetupBleFlowMode.download,
    onDownloadComplete: onDownloadComplete,
    showDownloadSuccess: showDownloadSuccess,
  );
}

Future<void> runZoneSetupApplyFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required Future<void> Function() onApplyComplete,
  required void Function(String message) showApplySuccess,
}) {
  return _runZoneSetupBleFlow(
    context: context,
    isMounted: isMounted,
    bleProcess: bleProcess,
    bleController: bleController,
    mode: ZoneSetupBleFlowMode.apply,
    onApplyComplete: onApplyComplete,
    showApplySuccess: showApplySuccess,
  );
}

Future<void> _runZoneSetupBleFlow({
  required BuildContext context,
  required bool Function() isMounted,
  required BleProcess bleProcess,
  required BleLogController bleController,
  required ZoneSetupBleFlowMode mode,
  Future<void> Function()? onDownloadComplete,
  Future<void> Function()? onApplyComplete,
  void Function(String message)? showDownloadSuccess,
  void Function(String message)? showApplySuccess,
}) async {
  bleProcess.maxOtherPacketsRetriesReached.value = false;

  if (mode == ZoneSetupBleFlowMode.download) {
    bleProcess.isZoneSetupFetchDone.value = false;
    bleProcess.isZoneSetupFetchCommandActive.value = true;
    unawaited(bleController.startZoneSetupFetch());
  } else {
    bleProcess.isZoneSetupApplyDone.value = false;
    bleProcess.isZoneSetupCommandApplyActive.value = true;
    unawaited(bleController.startZoneSetupApply());
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return _ZoneSetupBleProgressDialog(
        bleProcess: bleProcess,
        mode: mode,
        onSucceeded: () async {
          if (!dialogContext.mounted) return;
          Navigator.of(dialogContext, rootNavigator: true).pop();
          if (!isMounted()) return;

          if (mode == ZoneSetupBleFlowMode.download) {
            await onDownloadComplete?.call();
            if (isMounted()) {
              showDownloadSuccess?.call(StringConstants.zones);
            }
          } else {
            await onApplyComplete?.call();
            if (isMounted()) {
              showApplySuccess?.call(StringConstants.zones);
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

class _ZoneSetupBleProgressDialog extends StatefulWidget {
  const _ZoneSetupBleProgressDialog({
    required this.bleProcess,
    required this.mode,
    required this.onSucceeded,
    required this.onFailed,
  });

  final BleProcess bleProcess;
  final ZoneSetupBleFlowMode mode;
  final Future<void> Function() onSucceeded;
  final VoidCallback onFailed;

  @override
  State<_ZoneSetupBleProgressDialog> createState() =>
      _ZoneSetupBleProgressDialogState();
}

class _ZoneSetupBleProgressDialogState
    extends State<_ZoneSetupBleProgressDialog> {
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    widget.bleProcess.isZoneSetupFetchDone.addListener(_onFetchDone);
    widget.bleProcess.isZoneSetupApplyDone.addListener(_onApplyDone);
    widget.bleProcess.maxOtherPacketsRetriesReached.addListener(_onFailed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onFetchDone();
      _onApplyDone();
    });
  }

  @override
  void dispose() {
    widget.bleProcess.isZoneSetupFetchDone.removeListener(_onFetchDone);
    widget.bleProcess.isZoneSetupApplyDone.removeListener(_onApplyDone);
    widget.bleProcess.maxOtherPacketsRetriesReached.removeListener(_onFailed);
    super.dispose();
  }

  void _onFetchDone() {
    if (_finished || widget.mode != ZoneSetupBleFlowMode.download) return;
    if (!widget.bleProcess.isZoneSetupFetchDone.value) return;
    _finishSucceeded();
  }

  void _onApplyDone() {
    if (_finished || widget.mode != ZoneSetupBleFlowMode.apply) return;
    if (!widget.bleProcess.isZoneSetupApplyDone.value) return;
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
    return widget.mode == ZoneSetupBleFlowMode.download
        ? '${StringConstants.downloadingZone} 1/3'
        : '${StringConstants.applyingZone} 1/3';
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
