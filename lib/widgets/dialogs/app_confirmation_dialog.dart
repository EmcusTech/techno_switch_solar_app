import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

/// Confirmation dialog matching the delete-log-history popup:
/// primary header, close button, illustration, message, one primary action.
class AppConfirmationDialog<T> extends StatelessWidget {
  const AppConfirmationDialog({
    super.key,
    required this.message,
    required this.confirmLabel,
    required this.confirmValue,
    this.cancelValue,
    this.icon,
    this.extra,
    this.secondaryLabel,
    this.secondaryValue,
    this.confirmEnabled = true,
  });

  final String message;
  final String confirmLabel;
  final T confirmValue;
  final T? cancelValue;
  final Widget? icon;
  final Widget? extra;
  final String? secondaryLabel;
  final T? secondaryValue;
  final bool confirmEnabled;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ColorConstants.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 450),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ColoredBox(
              color: ColorConstants.primary,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        StringConstants.confirmation,
                        style: StyleConstants.white16w600Style,
                      ),
                    ),
                    IconButton(
                      onPressed:
                          () => Navigator.of(context).pop(cancelValue),
                      icon: const Icon(
                        Icons.close,
                        color: ColorConstants.white,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: Column(
                children: [
                  icon ?? SvgPicture.asset(AssetConstants.confirmDeleteIcon),
                  if (message.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: StyleConstants.textGray14w400Style,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (extra != null) ...[
                    const SizedBox(height: 16),
                    extra!,
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorConstants.primary,
                        disabledBackgroundColor: ColorConstants.primary
                            .withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed:
                          confirmEnabled
                              ? () => Navigator.of(context).pop(confirmValue)
                              : null,
                      child: Text(
                        confirmLabel,
                        style: StyleConstants.white14w600Style,
                      ),
                    ),
                  ),
                  if (secondaryLabel != null && secondaryValue != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: ColorConstants.borderLight),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: StyleConstants.textMuted14w400Style,
                          ),
                        ),
                        const Expanded(
                          child: Divider(color: ColorConstants.borderLight),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          side: const BorderSide(
                            color: ColorConstants.primary,
                            width: 1.5,
                          ),
                        ),
                        onPressed:
                            () => Navigator.of(context).pop(secondaryValue as T),
                        child: Text(
                          secondaryLabel!,
                          style: StyleConstants.primary14w600Style,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showAppConfirmationDialog<T>({
  required BuildContext context,
  required String message,
  required String confirmLabel,
  required T confirmValue,
  T? cancelValue,
  Widget? icon,
  Widget? extra,
  String? secondaryLabel,
  T? secondaryValue,
  bool confirmEnabled = true,
  bool barrierDismissible = false,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder:
        (_) => AppConfirmationDialog<T>(
          message: message,
          confirmLabel: confirmLabel,
          confirmValue: confirmValue,
          cancelValue: cancelValue,
          icon: icon,
          extra: extra,
          secondaryLabel: secondaryLabel,
          secondaryValue: secondaryValue,
          confirmEnabled: confirmEnabled,
        ),
  );
}
