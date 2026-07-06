import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/providers.dart';
import '../../mood/domain/mood_entry.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../../utils/date_formatter.dart';
import '../../rie/application/rie_service.dart';
import '../../rie/presentation/providers/rie_providers.dart';

class DashboardController extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;

  DashboardController(this._ref) : super(const AsyncValue.data(null));

  /// Log today's mood
  Future<void> selectMood(String moodName) async {
    final user = _ref.read(appUserProvider).value;
    if (user == null) return;

    state = const AsyncValue.loading();
    try {
      final dateStr = DateFormatter.toDateString(DateTime.now());
      final entry = MoodEntry(
        id: dateStr,
        mood: moodName,
        timestamp: DateTime.now(),
      );

      final moodRepo = _ref.read(moodRepositoryProvider);
      await moodRepo.logMood(user.uid, entry);

      // Log Analytics Event
      _ref.read(analyticsServiceProvider).logMoodCheckIn(moodName);

      // Trigger RIE recalculation
      _ref.read(rieServiceProvider).maybeRecalculate(user.uid, RIETrigger.moodLogged);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Toggle task completion for today
  Future<void> toggleTask(String taskId, bool completed) async {
    final user = _ref.read(appUserProvider).value;
    if (user == null) return;

    try {
      final tasksRepo = _ref.read(tasksRepositoryProvider);
      final dateStr = DateFormatter.toDateString(DateTime.now());
      await tasksRepo.toggleTask(user.uid, dateStr, taskId, completed);

      // Update Healing XP (+5 for check, -5 for uncheck)
      final int xpChange = completed ? 5 : -5;
      final int newXp = (user.healingXp + xpChange).clamp(0, 9999999);
      if (newXp != user.healingXp) {
        final updatedUser = user.copyWith(healingXp: newXp);
        await _ref.read(authRepositoryProvider).updateUser(updatedUser);
      }

      // Log Analytics Event if task completed
      if (completed) {
        _ref.read(analyticsServiceProvider).logTaskCompleted(taskId);
        // Trigger RIE recalculation
        _ref.read(rieServiceProvider).maybeRecalculate(user.uid, RIETrigger.ritualCompleted);
      }
    } catch (_) {
      // Fail silently for task toggling (optimistic UX)
    }
  }

  /// Reset the streak (user reports contact with Ex)
  Future<void> resetStreak() async {
    final user = _ref.read(appUserProvider).value;
    if (user == null) return;

    state = const AsyncValue.loading();
    try {
      final updatedUser = user.copyWith(
        lastContactDate: DateTime.now(),
      );
      final authRepo = _ref.read(authRepositoryProvider);
      await authRepo.updateUser(updatedUser);

      // Trigger RIE recalculation on streak reset
      _ref.read(rieServiceProvider).maybeRecalculate(user.uid, RIETrigger.streakChanged);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Use a streak shield to protect the streak from resetting
  Future<bool> useStreakShield() async {
    final user = _ref.read(appUserProvider).value;
    if (user == null || user.streakShieldsAvailable <= 0) return false;

    state = const AsyncValue.loading();
    try {
      final updatedUser = user.copyWith(
        streakShieldsAvailable: user.streakShieldsAvailable - 1,
      );
      final authRepo = _ref.read(authRepositoryProvider);
      await authRepo.updateUser(updatedUser);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  /// Check and refill streak shields weekly (max 1 shield)
  Future<void> checkAndRefillShields() async {
    final user = _ref.read(appUserProvider).value;
    if (user == null) return;

    final now = DateTime.now();
    final lastReset = user.lastShieldResetDate;
    final needsReset = lastReset == null || now.difference(lastReset).inDays >= 7;

    if (needsReset) {
      try {
        final updatedUser = user.copyWith(
          streakShieldsAvailable: 1,
          lastShieldResetDate: now,
        );
        await _ref.read(authRepositoryProvider).updateUser(updatedUser);
      } catch (_) {}
    }
  }

  /// Logout
  Future<void> logout() async {
    await _ref.read(authControllerProvider.notifier).logout();
  }
}

final dashboardControllerProvider =
    StateNotifierProvider<DashboardController, AsyncValue<void>>((ref) {
  return DashboardController(ref);
});
