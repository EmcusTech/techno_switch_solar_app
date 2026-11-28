import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';

/// Phone bottom sheets keep the curved red lip. Windows panes use a flat frame.
class PeripheralSheetChrome {
  static bool get flat => Platform.isWindows;

  static Color get lipColor =>
      flat ? ColorConstants.white : ColorConstants.primaryVariant;

  static double get lipPadding => flat ? 0 : 8;

  static BorderRadius topRadius({double phoneRadius = 50}) {
    if (flat) return BorderRadius.zero;
    return BorderRadius.vertical(top: Radius.circular(phoneRadius));
  }
}

/// Phone config sheets open at 75% of the screen. Windows sheets fill the
/// detail pane, so every tile uses the same area.
BoxConstraints peripheralSheetConstraints(BuildContext context) {
  if (PeripheralSheetChrome.flat) {
    return const BoxConstraints();
  }
  return BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75);
}

/// Same right inset as the dashboard tile list, so the Windows scrollbar
/// sits beside the fields.
EdgeInsets peripheralSheetScrollPadding({double top = 0, double bottom = 0}) {
  return EdgeInsets.only(
    top: top,
    bottom: bottom,
    right: PeripheralSheetChrome.flat ? 20 : 0,
  );
}

/// Windows panes place fields two across. Phone sheets stay one per row.
Widget peripheralSheetFieldGrid(List<Widget> fields) {
  if (!PeripheralSheetChrome.flat) {
    return Column(children: fields);
  }
  return LayoutBuilder(
    builder: (context, constraints) {
      const gap = 16.0;
      final width = (constraints.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        children: [
          for (final field in fields) SizedBox(width: width, child: field),
        ],
      );
    },
  );
}

class PeripheralSheetHeaderRow extends StatelessWidget {
  const PeripheralSheetHeaderRow({super.key});

  @override
  Widget build(BuildContext context) {
    if (PeripheralSheetChrome.flat) {
      return const SizedBox.shrink();
    }

    final close = Padding(
      padding: const EdgeInsets.only(right: 32),
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ColorConstants.blackMaterial.withValues(alpha: 0.06),
          ),
          child: const Icon(Icons.close, size: 20),
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [SvgPicture.asset(AssetConstants.bottomsheetLogo), close],
    );
  }
}

class PeripheralSheetDragHandle extends StatelessWidget {
  const PeripheralSheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    if (PeripheralSheetChrome.flat) {
      return const SizedBox.shrink();
    }
    return Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
