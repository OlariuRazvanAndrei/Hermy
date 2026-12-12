import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark or follow the phone. Saved on the phone, like the reminder.
class AppearanceService {
  AppearanceService._();

  static final AppearanceService instance = AppearanceService._();

  static const _modeKey = 'theme_mode';

  /// The app rebuilds its theme when this changes.
  final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_modeKey);
      mode.value = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    } on MissingPluginException {
      // Tests without a SharedPreferences mock: follow the phone.
    }
  }

  Future<void> setMode(ThemeMode value) async {
    mode.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_modeKey, value.name);
    } on MissingPluginException {
      // Tests without a SharedPreferences mock.
    }
  }
}
