import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers on the phone that the mascot already introduced itself.
class OnboardingService {
  OnboardingService._();

  static final OnboardingService instance = OnboardingService._();

  static const _doneKey = 'onboarding_done';

  /// If storage can't be read we say "done": better to skip the intro once
  /// than to trap the user in it.
  Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_doneKey) ?? false;
    } on MissingPluginException {
      return true;
    }
  }

  Future<void> markDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_doneKey, true);
    } on MissingPluginException {
      // Tests without a SharedPreferences mock.
    }
  }

  /// Shows the intro again on the next start (Laborator / testing).
  Future<void> reset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_doneKey);
    } on MissingPluginException {
      // Tests without a SharedPreferences mock.
    }
  }
}
