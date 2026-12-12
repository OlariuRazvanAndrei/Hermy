import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/json_utils.dart';
import 'nudge_rules.dart';
import 'screen_time_service.dart' show romaniaDay;

/// Local notifications wrapper over `flutter_local_notifications` plus
/// persistence for already-sent nudge keys (`shared_preferences`).
///
/// Kept generic (`show(title:, body:, id:)`) so other features (e.g. R2's daily
/// check-in reminder, #6) can reuse the same service with their own channel.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  /// Android channel used for mascot limit nudges.
  static const String nudgesChannelId = 'nudges';
  static const String nudgesChannelName = 'Nudge-uri de la mascotă';
  static const String nudgesChannelDescription =
      'Mesaje scurte de la mascotă când te apropii sau depășești o limită.';

  static const String _sentKeysPrefsKey = 'nudge_already_sent_keys';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Optional test hook so widget/unit tests can intercept shown notifications
  /// without needing a real Android NotificationManager.
  @visibleForTesting
  Future<void> Function({
    required int id,
    required String title,
    required String body,
    required String channelId,
  })? onShowForTest;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Initializes the plugin and creates the Android `nudges` channel.
  /// Safe to call multiple times (and from background isolates).
  Future<void> init() async {
    if (_initialized || !_isAndroid) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: settings);
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          nudgesChannelId,
          nudgesChannelName,
          description: nudgesChannelDescription,
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } on MissingPluginException {
      // Non-Android / unit test environment without native channel.
    } on Error {
      // Platform plugin was not registered (e.g. unit/widget tests).
    }
  }

  /// Requests Android 13+ (API 33+) `POST_NOTIFICATIONS` runtime permission.
  /// Returns true if granted (or on Android < 13 where no prompt is needed).
  Future<bool> requestPermission() async {
    if (onShowForTest != null) return true;
    if (!_isAndroid) return false;
    await init();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } on MissingPluginException {
      return false;
    } on Error {
      return false;
    }
  }

  /// Shows a local notification. Reusable by other roles (e.g. R2 daily reminder).
  Future<void> show({
    required String title,
    required String body,
    required int id,
    String channelId = nudgesChannelId,
    String channelName = nudgesChannelName,
    String? channelDescription = nudgesChannelDescription,
    String? payload,
  }) async {
    final testHook = onShowForTest;
    if (testHook != null) {
      await testHook(id: id, title: title, body: body, channelId: channelId);
      return;
    }
    if (!_isAndroid) return;
    await init();
    try {
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } on Error {
      // Platform plugin was not registered (e.g. unit/widget tests).
    }
  }

  /// Shows a mascot limit [nudge] on the `nudges` Android channel.
  Future<void> showNudge(Nudge nudge) => show(
        id: nudge.notificationId,
        title: nudge.title,
        body: nudge.body,
        channelId: nudgesChannelId,
        channelName: nudgesChannelName,
        channelDescription: nudgesChannelDescription,
        payload: nudge.sentKey,
      );

  /// Loads persisted `alreadySent` nudge keys (`"goalId|threshold|yyyy-MM-dd"`).
  Future<Set<String>> loadAlreadySent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_sentKeysPrefsKey);
      return list == null ? <String>{} : list.toSet();
    } on MissingPluginException {
      return <String>{};
    }
  }

  /// Persists newly sent nudge keys and drops keys from older Romania days so
  /// storage stays bounded.
  Future<void> markSent(
    Iterable<String> keys, {
    DateTime? now,
  }) async {
    if (keys.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = (prefs.getStringList(_sentKeysPrefsKey) ?? const [])
          .toSet();
      existing.addAll(keys);
      final todayStr = dateToJson(romaniaDay(now ?? DateTime.now()));
      final pruned = existing
          .where((k) => _keyDate(k) == null || _keyDate(k) == todayStr)
          .toList();
      await prefs.setStringList(_sentKeysPrefsKey, pruned);
    } on MissingPluginException {
      // Safe no-op in tests without SharedPreferences mock.
    }
  }

  String? _keyDate(String key) {
    final parts = key.split('|');
    return parts.length == 3 ? parts[2] : null;
  }
}
