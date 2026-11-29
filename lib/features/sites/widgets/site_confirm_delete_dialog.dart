import 'package:flutter/material.dart';
import 'package:Technoswitch/widgets/dialogs/app_confirmation_dialog.dart';

class SiteConfirmDeleteDialog {
  SiteConfirmDeleteDialog._();

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) {
    assert(title.isNotEmpty);
    return showAppConfirmationDialog<bool>(
      context: context,
      message: message,
      confirmLabel: confirmLabel,
      confirmValue: true,
      cancelValue: false,
    );
  }
}
