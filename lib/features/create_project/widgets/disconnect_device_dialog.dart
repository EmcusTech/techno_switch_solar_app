import 'package:flutter/material.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/widgets/dialogs/app_confirmation_dialog.dart';

class DisconnectDeviceDialog extends StatelessWidget {
  const DisconnectDeviceDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AppConfirmationDialog<bool>(
      message: StringConstants.goingBackWillDisconnectTheDeviceAreYouSure,
      confirmLabel: StringConstants.disconnect,
      confirmValue: true,
      cancelValue: false,
      icon: const Icon(
        Icons.link_off,
        color: ColorConstants.primary,
        size: 48,
      ),
    );
  }
}
