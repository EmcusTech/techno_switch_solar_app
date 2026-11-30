import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Technoswitch/features/splash/views/splash_screen.dart';
import 'package:Technoswitch/features/splash/views/windows/windows_splash_screen.dart';
import 'package:Technoswitch/utils/app/app_services.dart';
import 'package:Technoswitch/utils/app/navigation_service.dart';
import 'package:Technoswitch/utils/ble/ble_session_idle_timeout.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/widgets/windows/static_page_transitions.dart';
import 'package:Technoswitch/widgets/windows/windows_app_frame.dart';
import 'package:Technoswitch/widgets/windows/windows_layout_slack.dart';

class TechnoSwitchApp extends StatefulWidget {
  const TechnoSwitchApp({super.key});

  @override
  State<TechnoSwitchApp> createState() => _TechnoSwitchAppState();
}

class _TechnoSwitchAppState extends State<TechnoSwitchApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppServices.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final view = views.first;
    final logical = view.physicalSize / view.devicePixelRatio;
    debugPrint(
      'responsive size ${logical.width.toStringAsFixed(0)} x ${logical.height.toStringAsFixed(0)}',
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.detached) {
      AppServices.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => ScreenUtilInit(
    designSize: const Size(390, 844),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (_, _) {
      final app = SafeArea(
        child: BleSessionIdleTimeout(
          child: ScreenUtilPlusInit(
            autoRebuild: false,
            designSize: const Size(1440, 779),
            minTextAdapt: true,
            child: MaterialApp(
              navigatorKey: appNavigatorKey,
              debugShowCheckedModeBanner: false,
              navigatorObservers: <NavigatorObserver>[appRouteObserver],
              builder: (context, child) {
                final page = child ?? const SizedBox.shrink();
                if (!Platform.isWindows) return page;
                return WindowsAppFrame(child: page);
              },
              title: StringConstants.appTitle,
              theme: ThemeData(
                textTheme: GoogleFonts.interTextTheme(
                  Theme.of(context).textTheme,
                ),
                useMaterial3: true,
                pageTransitionsTheme: const PageTransitionsTheme(
                  builders: {
                    TargetPlatform.android:
                        PredictiveBackPageTransitionsBuilder(),
                    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.linux: ZoomPageTransitionsBuilder(),
                    TargetPlatform.windows: StaticPageTransitionsBuilder(),
                  },
                ),
              ),
              home:
                  Platform.isWindows
                      ? const WindowsSplashScreen()
                      : const SplashScreen(),
            ),
          ),
        ),
      );
      if (!Platform.isWindows) return app;
      return _WindowsLinearScale(child: app);
    },
  );
}

/// Lays Windows out on a canvas that matches the window's aspect ratio, then
/// scales that picture uniformly. Extra width/height past 1920×1032 is layout
/// slack (home gaps, dashboard columns) — not a stretch of the design.
class _WindowsLinearScale extends StatelessWidget {
  const _WindowsLinearScale({required this.child});

  static const Size design = Size(1920, 1032);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final windowW = constraints.maxWidth;
        final windowH = constraints.maxHeight;

        var canvasW = design.width;
        var canvasH = design.height;
        var extraW = 0.0;
        var extraH = 0.0;

        if (windowW > 0 && windowH > 0) {
          final windowRatio = windowW / windowH;
          final designRatio = design.width / design.height;
          if (windowRatio > designRatio) {
            canvasH = design.height;
            canvasW = design.height * windowRatio;
            extraW = canvasW - design.width;
          } else {
            canvasW = design.width;
            canvasH = design.width / windowRatio;
            extraH = canvasH - design.height;
          }
        }

        final view = View.of(context);
        final designQuery = MediaQueryData.fromView(view).copyWith(
          size: design,
          padding: EdgeInsets.zero,
          viewPadding: EdgeInsets.zero,
          viewInsets: EdgeInsets.zero,
        );

        ScreenUtil.configure(
          data: designQuery,
          designSize: const Size(390, 844),
          splitScreenMode: true,
          minTextAdapt: true,
        );

        // Canvas ratio matches the window, so fill is a uniform scale.
        return ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.center,
            child: SizedBox(
              width: canvasW,
              height: canvasH,
              child: WindowsLayoutSlack(
                extraWidth: extraW,
                extraHeight: extraH,
                child: MediaQuery(data: designQuery, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}
