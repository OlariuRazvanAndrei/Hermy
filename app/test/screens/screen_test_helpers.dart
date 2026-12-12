import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fixed timestamp for deterministic widget and golden tests:
/// 2026-12-12 14:00 Romania time (winter UTC+2 -> 12:00 UTC).
final DateTime demoFixedNow = DateTime.utc(2026, 12, 12, 12, 0);

/// Configures [ApiService] and [ScreenTimeService] to run strictly on the
/// deterministic 14-day demo dataset anchored at [demoFixedNow], and restores
/// global singletons automatically after the test finishes.
ApiService useDemoEnvironment() {
  SharedPreferences.setMockInitialValues({});
  final api = ApiService.create(demo: true, clock: () => demoFixedNow);
  final previousApiOverride = ApiService.instanceOverride;
  final previousDemo = ScreenTimeService.instance.demo;
  final previousScreenApiOverride = ScreenTimeService.instance.apiOverride;
  final previousNotificationHook = NotificationService.instance.onShowForTest;

  ApiService.instanceOverride = api;
  ScreenTimeService.instance.demo = true;
  ScreenTimeService.instance.apiOverride = api;
  NotificationService.instance.onShowForTest = null;

  addTearDown(() {
    ApiService.instanceOverride = previousApiOverride;
    ScreenTimeService.instance.demo = previousDemo;
    ScreenTimeService.instance.apiOverride = previousScreenApiOverride;
    NotificationService.instance.onShowForTest = previousNotificationHook;
  });

  return api;
}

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

bool _materialFontsLoaded = false;

/// Loads Roboto and MaterialIcons directly from the Flutter SDK cache so
/// golden screenshots render real glyphs instead of Ahem boxes without adding
/// any package dependency. Returns true when both font families were loaded.
Future<bool> loadFlutterMaterialFonts() async {
  if (_materialFontsLoaded) return true;
  final fontsDir = _findMaterialFontsDir();
  if (fontsDir == null) return false;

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
  var loadedRoboto = false;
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
  var loadedIcons = false;
  if (iconsFile.existsSync()) {
    final iconsLoader = FontLoader('MaterialIcons');
    final bytes = await iconsFile.readAsBytes();
    iconsLoader.addFont(Future.value(ByteData.sublistView(bytes)));
    await iconsLoader.load();
    loadedIcons = true;
  }

  _materialFontsLoaded = loadedRoboto && loadedIcons;
  return _materialFontsLoaded;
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

/// Golden comparator with a small pixel-diff tolerance so font anti-aliasing
/// differences between Windows and Linux CI do not cause false failures.
class TolerantGoldenFileComparator extends LocalFileComparator {
  TolerantGoldenFileComparator(
    super.testFile, {
    required this.precisionTolerance,
  });

  final double precisionTolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (!result.passed && result.diffPercent <= precisionTolerance) {
      return true;
    }
    if (!result.passed) {
      final error = await generateFailureOutput(result, golden, basedir);
      throw FlutterError(error);
    }
    return result.passed;
  }
}
