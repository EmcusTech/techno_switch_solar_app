import 'package:flutter/material.dart';

/// Extra design-canvas pixels past 1920×1032 after the Windows canvas is
/// expanded to match the window's aspect ratio. Restored 1920∶1032 windows
/// keep both values at zero.
class WindowsLayoutSlack extends InheritedWidget {
  const WindowsLayoutSlack({
    super.key,
    required this.extraWidth,
    required this.extraHeight,
    required super.child,
  });

  final double extraWidth;
  final double extraHeight;

  static WindowsLayoutSlack? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WindowsLayoutSlack>();
  }

  static double extraWidthOf(BuildContext context) {
    return maybeOf(context)?.extraWidth ?? 0;
  }

  static double extraHeightOf(BuildContext context) {
    return maybeOf(context)?.extraHeight ?? 0;
  }

  @override
  bool updateShouldNotify(WindowsLayoutSlack oldWidget) {
    return extraWidth != oldWidget.extraWidth ||
        extraHeight != oldWidget.extraHeight;
  }
}
