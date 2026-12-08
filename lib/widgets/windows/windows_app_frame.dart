import 'dart:async';

import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/widgets/common/app_notice.dart';
import 'package:Technoswitch/widgets/windows/windows_app_menu.dart';
import 'package:window_manager/window_manager.dart';

/// True while the Windows window is in fullscreen.
/// The dashboard fullscreen control writes this, and the frame hides the
/// custom title bar while it is true.
final ValueNotifier<bool> windowsFullScreen = ValueNotifier<bool>(false);

class WindowsAppFrame extends StatefulWidget {
  const WindowsAppFrame({super.key, required this.child});

  final Widget child;

  @override
  State<WindowsAppFrame> createState() => _WindowsAppFrameState();
}

class _WindowsAppFrameState extends State<WindowsAppFrame> {
  late final OverlayEntry _frameEntry = OverlayEntry(builder: _buildFrame);

  @override
  void didUpdateWidget(WindowsAppFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    _frameEntry.markNeedsBuild();
  }

  Widget _buildFrame(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: windowsFullScreen,
      builder: (context, fullScreen, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!fullScreen) const WindowsAppMenuBar(),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: windowsNoticeRevision,
                builder: (context, _, child) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      child!,
                      if (hasWindowsNotices)
                        const Positioned(
                          top: 16,
                          right: 16,
                          child: WindowsNoticeLayer(),
                        ),
                    ],
                  );
                },
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _WindowsAspectRatioEnforcer(
      child: Overlay(initialEntries: [_frameEntry]),
    );
  }
}

/// [window_manager] only applies [setAspectRatio] during edge-drag resize.
/// Moving to another display uses DPI/work-area sizes and skips that hook.
class _WindowsAspectRatioEnforcer extends StatefulWidget {
  const _WindowsAspectRatioEnforcer({required this.child});

  final Widget child;

  @override
  State<_WindowsAspectRatioEnforcer> createState() =>
      _WindowsAspectRatioEnforcerState();
}

class _WindowsAspectRatioEnforcerState
    extends State<_WindowsAspectRatioEnforcer>
    with WindowListener, WidgetsBindingObserver {
  static const double _ratio = 1920 / 1032;
  static const Size _minSize = Size(960, 516);

  Timer? _debounce;
  bool _enforcing = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    windowManager.removeListener(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void onWindowMoved() => _schedule();

  @override
  void onWindowUnmaximize() => _schedule();

  @override
  void onWindowRestore() => _schedule();

  @override
  void didChangeMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final view = views.first;
    final logical = view.physicalSize / view.devicePixelRatio;
    if (logical.height <= 0) return;
    if ((logical.width / logical.height - _ratio).abs() < 0.01) return;
    _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 80), _enforce);
  }

  Future<void> _enforce() async {
    if (!mounted || _enforcing) return;
    if (await windowManager.isFullScreen()) return;
    if (await windowManager.isMaximized()) return;

    _enforcing = true;
    try {
      await windowManager.setAspectRatio(_ratio);
      final size = await windowManager.getSize();
      var width = size.width;
      var height = width / _ratio;
      if ((size.height - height).abs() < 2) return;

      if (width < _minSize.width) {
        width = _minSize.width;
        height = width / _ratio;
      }
      if (height < _minSize.height) {
        height = _minSize.height;
        width = height * _ratio;
      }
      await windowManager.setSize(Size(width, height));
    } finally {
      _enforcing = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class WindowsAppMenuBar extends StatefulWidget {
  const WindowsAppMenuBar({super.key});

  @override
  State<WindowsAppMenuBar> createState() => _WindowsAppMenuBarState();
}

class _WindowsAppMenuBarState extends State<WindowsAppMenuBar>
    with WindowListener {
  bool _maximized = true;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _syncMaximized();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _syncMaximized() async {
    final maximized = await windowManager.isMaximized();
    if (!mounted || maximized == _maximized) return;
    setState(() => _maximized = maximized);
  }

  @override
  void onWindowMaximize() {
    if (!mounted) return;
    setState(() => _maximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (!mounted) return;
    setState(() => _maximized = false);
  }

  @override
  void onWindowRestore() {
    _syncMaximized();
  }

  Future<void> _toggleMaximized() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
      return;
    }
    await windowManager.maximize();
  }

  @override
  Widget build(BuildContext context) {
    final ButtonStyle itemStyle = ButtonStyle(
      foregroundColor: const WidgetStatePropertyAll(ColorConstants.black),
      textStyle: WidgetStatePropertyAll(
        GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      visualDensity: VisualDensity.compact,
      alignment: Alignment.centerLeft,
    );
    final MenuStyle popupStyle = MenuStyle(
      backgroundColor: const WidgetStatePropertyAll(ColorConstants.white),
      surfaceTintColor: const WidgetStatePropertyAll(
        ColorConstants.transparent,
      ),
      elevation: const WidgetStatePropertyAll(2),
    );

    return Material(
      surfaceTintColor: ColorConstants.white,
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ColorConstants.white,
          border: const Border(
            bottom: BorderSide(color: ColorConstants.borderGray),
          ),
          boxShadow: [
            BoxShadow(
              color: ColorConstants.white,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: SizedBox(
          height: 82,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                // color: ColorConstants.primary,
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: 8,
                          ),
                          child: SvgPicture.asset(AssetConstants.logo),
                        ),
                        const IgnorePointer(
                          child: Text(
                            StringConstants.appTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ColorConstants.black,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: DragToMoveArea(child: SizedBox.expand()),
                        ),
                        _CaptionButton(
                          icon: Icons.remove,
                          onPressed: () => windowManager.minimize(),
                        ),
                        _CaptionButton(
                          icon:
                              _maximized
                                  ? Icons.filter_none
                                  : Icons.crop_square,
                          onPressed: _toggleMaximized,
                        ),
                        _CaptionButton(
                          icon: Icons.close,
                          close: true,
                          onPressed: WindowsAppMenu.exitApp,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(color: ColorConstants.borderGray, height: 1),
              IgnorePointer(
                ignoring: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MenuBar(
                      style: const MenuStyle(
                        backgroundColor: WidgetStatePropertyAll(
                          ColorConstants.white,
                        ),
                        surfaceTintColor: WidgetStatePropertyAll(
                          ColorConstants.transparent,
                        ),
                        elevation: WidgetStatePropertyAll(0),
                        padding: WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 1),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      children: [
                        SizedBox(
                          width: 55,
                          child: SubmenuButton(
                            style: itemStyle,
                            menuStyle: popupStyle,
                            menuChildren: [
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.openNewSite,
                                child: const Text(StringConstants.newSite),
                              ),
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.exitApp,
                                child: const Text('Exit'),
                              ),
                            ],
                            child: const Text(
                              'File',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 70,
                          child: SubmenuButton(
                            style: itemStyle,
                            menuStyle: popupStyle,
                            menuChildren: [
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.openConnect,
                                child: const Text(StringConstants.connect),
                              ),
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.openLiveEvents,
                                child: const Text(StringConstants.liveEvents),
                              ),
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.openRetrieveLog,
                                child: const Text(StringConstants.retrieveLog),
                              ),
                            ],
                            child: const Text(
                              StringConstants.panel,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 80,
                          child: SubmenuButton(
                            style: itemStyle,
                            menuStyle: popupStyle,
                            menuChildren: [
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.openSettings,
                                child: const Text(
                                  StringConstants.projectSettings,
                                ),
                              ),
                            ],
                            child: const Text(
                              StringConstants.setting,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 60,
                          child: SubmenuButton(
                            style: itemStyle,
                            menuStyle: popupStyle,
                            menuChildren: [
                              MenuItemButton(
                                style: itemStyle,
                                onPressed: WindowsAppMenu.openHelp,
                                child: const Text(StringConstants.helpSupport),
                              ),
                            ],
                            child: const Text(
                              StringConstants.help,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Visibility(
                      visible: DemoBle.enabled,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 24.0),
                        child: Text(
                          "Demo Mode",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptionButton extends StatelessWidget {
  const _CaptionButton({
    required this.icon,
    required this.onPressed,
    this.close = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool close;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50,
      height: 56,
      child: IconButton(
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            final hovered =
                states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed);
            if (close && hovered) return ColorConstants.white;
            return ColorConstants.black;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (!states.contains(WidgetState.hovered) &&
                !states.contains(WidgetState.pressed)) {
              return ColorConstants.transparent;
            }
            if (!close) return ColorConstants.backgroundSubtle;
            return states.contains(WidgetState.pressed)
                ? const Color(0xFFC50F1F)
                : const Color(0xFFE81123);
          }),
        ),
        icon: Icon(icon, size: close ? 16 : 14),
      ),
    );
  }
}
