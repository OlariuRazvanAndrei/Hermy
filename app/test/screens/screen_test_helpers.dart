import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/appearance_service.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:hermes_app/widgets/mascot_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fixed timestamp for deterministic widget and golden tests:
/// 2026-12-12 14:00 Romania time (winter UTC+2 -> 12:00 UTC).
final DateTime demoFixedNow = DateTime.utc(2026, 12, 12, 12, 0);

/// Configures [ApiService], [ScreenTimeService], onboarding and theme to run
/// strictly on the deterministic 14-day demo dataset anchored at
/// [demoFixedNow], and restores global singletons automatically on teardown.
ApiService useDemoEnvironment() {
  // Skip the first-run onboarding screen so AppGate opens RootNavigation directly.
  SharedPreferences.setMockInitialValues({'onboarding_done': true});
  final api = ApiService.create(demo: true, clock: () => demoFixedNow);
  final previousApiOverride = ApiService.instanceOverride;
  final previousDemo = ScreenTimeService.instance.demo;
  final previousScreenApiOverride = ScreenTimeService.instance.apiOverride;
  final previousNotificationHook = NotificationService.instance.onShowForTest;
  final previousThemeMode = AppearanceService.instance.mode.value;

  ApiService.instanceOverride = api;
  ScreenTimeService.instance.demo = true;
  ScreenTimeService.instance.apiOverride = api;
  NotificationService.instance.onShowForTest = null;
  AppearanceService.instance.mode.value = ThemeMode.light;

  addTearDown(() {
    ApiService.instanceOverride = previousApiOverride;
    ScreenTimeService.instance.demo = previousDemo;
    ScreenTimeService.instance.apiOverride = previousScreenApiOverride;
    NotificationService.instance.onShowForTest = previousNotificationHook;
    AppearanceService.instance.mode.value = previousThemeMode;
  });

  return api;
}

/// Finds a visible [MascotView] currently displaying [state].
Finder mascotIn(MascotState state) => find.byWidgetPredicate(
      (widget) => widget is MascotView && widget.state == state,
    );

/// Standard phone viewport used for widget and golden tests (412x915 dp).
const Size demoPhoneLogicalSize = Size(412, 915);

/// Sets a realistic portrait phone viewport and resets it on teardown.
void setPhoneViewport(WidgetTester tester, {double devicePixelRatio = 1.0}) {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = Size(
    demoPhoneLogicalSize.width * devicePixelRatio,
    demoPhoneLogicalSize.height * devicePixelRatio,
  );
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Pumps through the simulated [ApiService] delays (250 ms reads, 600 ms chat).
Future<void> pumpUntilLoaded(WidgetTester tester, {int steps = 6}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

bool _appFontsLoaded = false;

/// Loads Roboto and MaterialIcons from the Flutter SDK cache plus the app's
/// bundled BricolageGrotesque font so golden screenshots render real glyphs
/// without adding any package dependency.
Future<bool> loadAppFonts() async {
  if (_appFontsLoaded) return true;
  final fontsDir = _findMaterialFontsDir();
  var loadedRoboto = false;
  var loadedIcons = false;

  if (fontsDir != null) {
    const robotoFiles = [
      'roboto-thin.ttf',
      'roboto-thinitalic.ttf',
      'roboto-light.ttf',
      'roboto-lightitalic.ttf',
      'roboto-regular.ttf',
      'roboto-italic.ttf',
      'roboto-medium.ttf',
      'roboto-mediumitalic.ttf',
      'roboto-bold.ttf',
      'roboto-bolditalic.ttf',
      'roboto-black.ttf',
      'roboto-blackitalic.ttf',
    ];

    final robotoLoader = FontLoader('Roboto');
    for (final name in robotoFiles) {
      final file = File('${fontsDir.path}${Platform.pathSeparator}$name');
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        robotoLoader.addFont(Future.value(ByteData.sublistView(bytes)));
        loadedRoboto = true;
      }
    }
    if (loadedRoboto) {
      await robotoLoader.load();
    }

    final iconsFile = File(
      '${fontsDir.path}${Platform.pathSeparator}materialicons-regular.otf',
    );
    if (iconsFile.existsSync()) {
      final iconsLoader = FontLoader('MaterialIcons');
      final bytes = await iconsFile.readAsBytes();
      iconsLoader.addFont(Future.value(ByteData.sublistView(bytes)));
      await iconsLoader.load();
      loadedIcons = true;
    }
  }

  final voiceFile = File(
    ['assets', 'fonts', 'BricolageGrotesque.ttf'].join(Platform.pathSeparator),
  );
  if (voiceFile.existsSync()) {
    final voiceLoader = FontLoader('BricolageGrotesque');
    final bytes = await voiceFile.readAsBytes();
    voiceLoader.addFont(Future.value(ByteData.sublistView(bytes)));
    await voiceLoader.load();
  }

  // Load Phosphor Duotone icon font from package assets so golden tests render
  // real duotone glyphs instead of missing-glyph tofu boxes.
  try {
    final duotoneBytes = await rootBundle.load(
      'packages/phosphoricons_flutter/lib/fonts/Phosphor-Duotone.ttf',
    );
    final duotoneLoader =
        FontLoader('packages/phosphoricons_flutter/PhosphorDuotone')
          ..addFont(Future.value(duotoneBytes));
    await duotoneLoader.load();
  } catch (_) {
    // Non-fatal in minimal unit test environments without package assets.
  }

  _appFontsLoaded = loadedRoboto && loadedIcons;
  return _appFontsLoaded;
}

Directory? _findMaterialFontsDir() {
  final sep = Platform.pathSeparator;
  final rel = ['bin', 'cache', 'artifacts', 'material_fonts'].join(sep);

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    final dir = Directory('$flutterRoot$sep$rel');
    if (dir.existsSync()) return dir;
  }

  // Fallback: walk up from the Dart/Flutter executable inside the SDK.
  var current = File(Platform.resolvedExecutable).parent;
  for (var depth = 0; depth < 8; depth++) {
    final candidate = Directory('${current.path}$sep$rel');
    if (candidate.existsSync()) return candidate;
    final parent = current.parent;
    if (parent.path == current.path) break;
    current = parent;
  }
  return null;
}
