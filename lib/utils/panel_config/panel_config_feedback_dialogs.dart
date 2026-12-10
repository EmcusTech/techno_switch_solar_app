import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

/// Shared apply / download / save dialog size so progress and success match.
class PanelConfigDialogFrame extends StatelessWidget {
  const PanelConfigDialogFrame({super.key, required this.child});

  static const double width = 420;
  static const double height = 240;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ColorConstants.white,
      constraints: const BoxConstraints.tightFor(width: width, height: height),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}

/// Spinner / error body used by every tile apply and download progress dialog.
class PanelConfigProgressDialog extends StatelessWidget {
  const PanelConfigProgressDialog({
    super.key,
    required this.failed,
    required this.processDesc,
    required this.statusFor,
    required this.onClose,
  });

  final bool failed;
  final ValueListenable<String> processDesc;
  final String Function(String processDesc) statusFor;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return PanelConfigDialogFrame(
      child: ValueListenableBuilder<String>(
        valueListenable: processDesc,
        builder: (_, desc, __) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!failed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 38),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: ColorConstants.primary,
                    ),
                  ),
                )
              else
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: ColorConstants.errorIconBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: ColorConstants.errorPink,
                    size: 32,
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                statusFor(desc),
                style: StyleConstants.textDark16w600Style.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                textAlign: TextAlign.center,
              ),
              if (failed) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorConstants.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: onClose,
                    child: Text(
                      StringConstants.close,
                      style: StyleConstants.white16w600Style,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

void showPanelApplySuccessDialog(
  BuildContext context,
  BleProcess bleProcess,
  String message, {
  String? subtitle,
  VoidCallback? onDismissed,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final String resolvedSubtitle =
          subtitle ??
          'The $message has been successfully applied to the device.';

      Future.delayed(const Duration(seconds: 2), () {
        if (dialogContext.mounted) {
          Navigator.of(dialogContext, rootNavigator: true).pop();
          bleProcess.isExtOutApplyDone.value = false;
          bleProcess.isInputSetupApplyDone.value = false;
          bleProcess.isRelaySetupApplyDone.value = false;
          bleProcess.isZoneSetupApplyDone.value = false;
          bleProcess.isLBusSetupApplyDone.value = false;
          bleProcess.isRadioSetupApplyDone.value = false;
          bleProcess.isSounderSetupApplyDone.value = false;
          bleProcess.isServiceDueApplyDone.value = false;
          bleProcess.isAccessCodeSetupApplyDone.value = false;
          bleProcess.isPanelInfoSetupApplyDone.value = false;
          bleProcess.isGeneralModuleSetupApplyDone.value = false;
          onDismissed?.call();
        }
      });
      return PanelConfigDialogFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: ColorConstants.successBackgroundLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  AssetConstants.checkCircleIcon,
                  height: 40,
                  width: 40,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$message Applied',
              style: StyleConstants.textDark20w700Style,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              resolvedSubtitle,
              style: StyleConstants.textMuted14w400Style,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    },
  );
}

void showPanelSaveSuccessDialog(
  BuildContext context,
  String message, {
  String? subtitle,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      Future.delayed(const Duration(seconds: 2), () {
        if (dialogContext.mounted) {
          Navigator.of(dialogContext, rootNavigator: true).pop();
        }
      });
      return PanelConfigDialogFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: ColorConstants.successBackgroundLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  AssetConstants.checkCircleIcon,
                  height: 40,
                  width: 40,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pattern Config',
              style: StyleConstants.textDark20w700Style,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle ?? '$message saved successfully',
              style: StyleConstants.textMuted14w400Style,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    },
  );
}

bool isOtherLinkTransferMessage(String message) {
  return message == StringConstants.ctrlBleWorking ||
      message == StringConstants.ctrlUsbWorking;
}

void showPanelAccessDeniedDialog(
  BuildContext context, {
  int sessionAccessLevel = 0,
}) {
  final bool dueToLevel2 =
      sessionAccessLevel == BleConstants.accessKeyLevel.level2;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      Future.delayed(const Duration(seconds: 2), () {
        if (dialogContext.mounted) {
          Navigator.of(dialogContext, rootNavigator: true).pop();
        }
      });
      return PanelConfigDialogFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: ColorConstants.errorIconBackground,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: ColorConstants.errorPink,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              StringConstants.ctrlAccessDenied,
              style: StyleConstants.textDark20w700Style,
              textAlign: TextAlign.center,
            ),
            if (dueToLevel2) ...[
              const SizedBox(height: 8),
              Text(
                StringConstants.ctrlAccessDeniedDueToLevel2,
                style: StyleConstants.textMuted14w400Style,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      );
    },
  );
}

void showOtherLinkTransferDialog(BuildContext context, String message) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      Future.delayed(const Duration(seconds: 2), () {
        if (dialogContext.mounted) {
          Navigator.of(dialogContext, rootNavigator: true).pop();
        }
      });
      return PanelConfigDialogFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: ColorConstants.errorIconBackground,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: ColorConstants.errorPink,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: StyleConstants.textDark20w700Style,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    },
  );
}

void dismissPanelConfigProgressOnFailure({
  required BuildContext dialogContext,
  required BuildContext hostContext,
  required bool Function() isHostMounted,
  required BleProcess bleProcess,
}) {
  final String message = bleProcess.processDesc.value;
  final bool accessDenied = message == StringConstants.ctrlAccessDenied;
  final bool otherLink = isOtherLinkTransferMessage(message);
  bleProcess.maxOtherPacketsRetriesReached.value = false;
  if (!dialogContext.mounted) return;
  Navigator.of(dialogContext, rootNavigator: true).pop();
  if (!isHostMounted()) return;
  if (accessDenied) {
    showPanelAccessDeniedDialog(
      hostContext,
      sessionAccessLevel: bleProcess.sessionAccessLevel.value,
    );
    return;
  }
  if (otherLink) showOtherLinkTransferDialog(hostContext, message);
}

void showPanelDownloadSuccessDialog(BuildContext context, String message) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      Future.delayed(const Duration(seconds: 2), () {
        if (dialogContext.mounted) {
          Navigator.of(dialogContext, rootNavigator: true).pop();
        }
      });
      return PanelConfigDialogFrame(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: ColorConstants.successBackgroundLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  AssetConstants.checkCircleIcon,
                  height: 40,
                  width: 40,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$message Downloaded',
              style: StyleConstants.textDark20w700Style,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'The $message has been successfully downloaded from the device.',
              style: StyleConstants.textMuted14w400Style,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    },
  );
}
