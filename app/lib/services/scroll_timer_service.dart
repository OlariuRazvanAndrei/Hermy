import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal.dart';

/// Apps where scrolling has no natural end. The timer also watches every app
/// that has a `screen_limit` goal.
const List<String> kDefaultScrollApps = [
  'com.instagram.android',
  'com.google.android.youtube', // Shorts live inside the YouTube app
  'com.zhiliaoapp.musically', // TikTok
  'com.ss.android.ugc.trill', // TikTok (other regions)
  'com.zhiliaoapp.musically.go', // TikTok Lite
  'com.facebook.katana',
  'com.snapchat.android',
  'com.twitter.android',
  'com.reddit.frontpage',
];

const String _enabledPrefsKey = 'scroll_timer_enabled';

/// The floating anti-scroll timer: a small semi-transparent clock drawn by
/// `ScrollTimerService.kt` over Instagram, YouTube, TikTok... while they are
/// open. Android only; everything here is a thin wrapper over the
/// `hermes/scroll_timer` method channel.
class ScrollTimerService {
  ScrollTimerService._();

  static final ScrollTimerService instance = ScrollTimerService._();

  static const MethodChannel _channel = MethodChannel('hermes/scroll_timer');

  /// Lets widget tests run without the native side.
  @visibleForTesting
  bool? supportedOverride;

  bool get isSupported =>
      supportedOverride ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  /// The default apps plus the apps of the user's `screen_limit` goals.
  static List<String> watchedApps(List<Goal> goals) => {
        ...kDefaultScrollApps,
        for (final goal in goals)
          if (goal.isScreenLimit && goal.app != null && goal.app!.isNotEmpty)
            goal.app!,
      }.toList();

  Future<bool> isEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_enabledPrefsKey) ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> canDrawOverlays() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens Settings > Display over other apps for Hermes.
  Future<void> openOverlaySettings() =>
      _channel.invokeMethod<void>('openOverlaySettings');

  /// Starts the timer (or updates its app list). Returns false while the
  /// overlay permission is missing.
  Future<bool> start(List<String> apps) async {
    if (!await canDrawOverlays()) return false;
    try {
      await _channel.invokeMethod<void>('start', {'packages': apps});
      await _saveEnabled(true);
      return true;
    } on PlatformException catch (e) {
      debugPrint('Scroll timer did not start: $e');
      return false;
    }
  }

  Future<void> stop() async {
    await _saveEnabled(false);
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Nothing native to stop (tests).
    }
  }

  /// Starts the timer again if the user had it on, e.g. after the phone
  /// restarted. Safe to call on every app start.
  Future<void> restoreIfEnabled(List<Goal> goals) async {
    if (!isSupported || !await isEnabled()) return;
    await start(watchedApps(goals));
  }

  Future<void> _saveEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledPrefsKey, enabled);
    } on MissingPluginException {
      // No SharedPreferences in pure unit tests.
    }
  }
}
