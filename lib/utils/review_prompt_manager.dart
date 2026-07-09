import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/auth/domain/app_user.dart';

class ReviewPromptManager {
  ReviewPromptManager._();

  static const String _prefKey = 'has_prompted_review';

  /// Prevents concurrent / stacked dialogs when the dashboard rebuilds.
  static bool _isShowing = false;

  /// In-memory guard so we only attempt once per app session.
  static bool _checkedThisSession = false;

  static Future<void> checkAndShow(
    BuildContext context, {
    required AppUser user,
    required int journalsCount,
    required int moodLogsCount,
  }) async {
    // Never stack dialogs or re-check every rebuild.
    if (_isShowing || _checkedThisSession) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final hasPrompted = prefs.getBool(_prefKey) ?? false;

      if (hasPrompted) {
        _checkedThisSession = true;
        return;
      }

      final bool meetStreak = user.noContactStreak >= 7;
      final bool meetJournals = journalsCount >= 3;
      final bool meetMoods = moodLogsCount >= 5;

      if (!(meetStreak || meetJournals || meetMoods)) return;
      if (!context.mounted) return;

      // Mark before showing so rebuilds / concurrent calls cannot re-open it.
      _isShowing = true;
      _checkedThisSession = true;
      await prefs.setBool(_prefKey, true);

      if (!context.mounted) {
        _isShowing = false;
        return;
      }

      await _showReviewDialog(context);
    } catch (_) {
      // Ignore preference / dialog errors; never crash the dashboard.
    } finally {
      _isShowing = false;
    }
  }

  static Future<void> _showReviewDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Enjoying Move On? 🌟'),
          content: const Text(
            'Your healing journey is important to us. If you find Move On helpful, please take a moment to rate us. It helps other people find support and recovery resources too!',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Later'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text(
                'Don\'t Ask Again',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Thank you! Redirecting to App Store...'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: const Text(
                'Rate Now',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }
}
