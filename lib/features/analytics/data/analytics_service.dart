import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  AnalyticsService();

  Future<void> logAppOpen() async {
    try {
      await _analytics.logAppOpen();
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logMoodCheckIn(String mood) async {
    try {
      await _analytics.logEvent(
        name: 'mood_check_in',
        parameters: {'mood': mood},
      );
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logJournalCreated() async {
    try {
      await _analytics.logEvent(name: 'journal_created');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logTaskCompleted(String taskId) async {
    try {
      await _analytics.logEvent(
        name: 'task_completed',
        parameters: {'task_id': taskId},
      );
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logEmergencyClicked() async {
    try {
      await _analytics.logEvent(name: 'emergency_clicked');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logAchievementUnlocked(String achievementId) async {
    try {
      await _analytics.logEvent(
        name: 'achievement_unlocked',
        parameters: {'achievement_id': achievementId},
      );
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logCoachOpened() async {
    try {
      await _analytics.logEvent(name: 'coach_opened');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logCoachMessageSent() async {
    try {
      await _analytics.logEvent(name: 'coach_message_sent');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logCoachResponseGenerated() async {
    try {
      await _analytics.logEvent(name: 'coach_response_generated');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logSosTriggered() async {
    try {
      await _analytics.logEvent(name: 'sos_triggered');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logReflectionCompleted() async {
    try {
      await _analytics.logEvent(name: 'reflection_completed');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logDailyLimitReached() async {
    try {
      await _analytics.logEvent(name: 'daily_limit_reached');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logOnboardingStarted() async {
    try {
      await _analytics.logEvent(name: 'onboarding_started');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logOnboardingStepCompleted(int step) async {
    try {
      await _analytics.logEvent(
        name: 'onboarding_step_completed',
        parameters: {'step': step},
      );
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logOnboardingCompleted() async {
    try {
      await _analytics.logEvent(name: 'onboarding_completed');
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  Future<void> logOnboardingAbandoned({
    required int currentStep,
    required int timeSpentSeconds,
  }) async {
    try {
      await _analytics.logEvent(
        name: 'onboarding_abandoned',
        parameters: {
          'current_step': currentStep,
          'time_spent_seconds': timeSpentSeconds,
        },
      );
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }
}
