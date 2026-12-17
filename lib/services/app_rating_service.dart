import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppRatingService {
  static const _kAppOpenCount = 'app_open_count';
  static const _kLastRatingPrompt = 'last_rating_prompt';
  static const _kUserRated = 'user_has_rated';
  static const _kUserDeclinedCount = 'user_declined_count';

  // Prompt after these many app opens
  static const int _firstPromptAfter = 5;
  // Re-prompt after this many MORE opens (if user said "Later")
  static const int _rePromptInterval = 15;
  // Max times to ask (don't annoy users forever)
  static const int _maxDeclines = 3;

  static Future<void> trackAppOpen() async {
    final prefs = await SharedPreferences.getInstance();
    final count = (prefs.getInt(_kAppOpenCount) ?? 0) + 1;
    await prefs.setInt(_kAppOpenCount, count);
  }

  static Future<bool> shouldPromptRating() async {
    final prefs = await SharedPreferences.getInstance();

    // User already rated — never ask again
    final hasRated = prefs.getBool(_kUserRated) ?? false;
    if (hasRated) return false;

    // User declined too many times — stop asking
    final declinedCount = prefs.getInt(_kUserDeclinedCount) ?? 0;
    if (declinedCount >= _maxDeclines) return false;

    final openCount = prefs.getInt(_kAppOpenCount) ?? 0;
    final lastPromptAt = prefs.getInt(_kLastRatingPrompt) ?? 0;

    // First time prompt
    if (lastPromptAt == 0 && openCount >= _firstPromptAfter) return true;

    // Re-prompt after interval
    if (lastPromptAt > 0 && (openCount - lastPromptAt) >= _rePromptInterval) {
      return true;
    }

    return false;
  }

  static Future<void> markPromptShown() async {
    final prefs = await SharedPreferences.getInstance();
    final openCount = prefs.getInt(_kAppOpenCount) ?? 0;
    await prefs.setInt(_kLastRatingPrompt, openCount);
  }

  static Future<void> markUserRated() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kUserRated, true);
  }

  static Future<void> markUserDeclined() async {
    final prefs = await SharedPreferences.getInstance();
    final count = (prefs.getInt(_kUserDeclinedCount) ?? 0) + 1;
    await prefs.setInt(_kUserDeclinedCount, count);
  }

  /// Try native in-app review (silent on debug builds)
  static Future<void> requestNativeReview() async {
    final inAppReview = InAppReview.instance;
    try {
      if (await inAppReview.isAvailable()) {
        await inAppReview.requestReview();
      } else {
        await inAppReview.openStoreListing(appStoreId: '1373129135');
      }
    } catch (e) {
      debugPrint('Native review error: $e');
    }
  }
}
