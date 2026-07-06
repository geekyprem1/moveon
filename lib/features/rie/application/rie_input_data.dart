import '../../auth/domain/app_user.dart';
import '../../mood/domain/mood_entry.dart';
import '../../journal/domain/journal_entry.dart';
import '../../emergency/domain/emergency_click.dart';
import '../domain/models/rie_snapshot.dart';

/// Maps mood string to numeric score for calculations
class MoodScoreMapper {
  static const Map<String, int> _map = {
    'Terrible': 1,
    'Sad': 2,
    'Okay': 3,
    'Better': 4,
    'Great': 5,
  };

  static int toScore(MoodEntry entry) => _map[entry.mood] ?? 3;
  static int fromString(String mood) => _map[mood] ?? 3;
}

/// Aggregated input data fed into all RIE engine calculations.
/// All filtering and date windowing happens here, not in engines.
class RIEInputData {
  final AppUser user;
  final List<MoodEntry> moodHistory;         // All mood logs, newest first
  final List<JournalEntry> journals;         // All journals from Hive
  final int completedTasksCount7d;           // Tasks completed in last 7 days
  final int completedTasksCount14d;          // Tasks completed in last 14 days
  final int totalTaskSlotsPerDay;            // Number of daily tasks available (default: 6)
  final List<EmergencyClick> sosClicks;      // All SOS emergency clicks
  final int coachMessages7d;                 // Coach messages sent in last 7 days
  final RIESnapshot? previousSnapshot;       // Previous snapshot for delta computation

  const RIEInputData({
    required this.user,
    required this.moodHistory,
    required this.journals,
    required this.completedTasksCount7d,
    required this.completedTasksCount14d,
    required this.totalTaskSlotsPerDay,
    required this.sosClicks,
    required this.coachMessages7d,
    this.previousSnapshot,
  });

  // ── Computed Helpers ──────────────────────────────────────────────────────

  int get streakDays => user.noContactStreak;

  int get daysPostBreakup {
    final bp = user.breakupDate;
    if (bp == null) return 0;
    return DateTime.now().difference(bp).inDays.clamp(0, 9999);
  }

  /// Days since last relapse = current streak value
  /// (streak resets to 0 when lastContactDate = now, so streak IS daysSinceLastRelapse)
  int get daysSinceLastRelapse => streakDays;

  List<MoodEntry> get moodLast14d {
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    return moodHistory.where((m) => m.timestamp.isAfter(cutoff)).toList();
  }

  List<MoodEntry> get moodLast7d {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return moodHistory.where((m) => m.timestamp.isAfter(cutoff)).toList();
  }

  List<JournalEntry> get journalsLast7d {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return journals.where((j) => !j.isDeleted && j.date.isAfter(cutoff)).toList();
  }

  List<EmergencyClick> get sosLast14d {
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    return sosClicks.where((s) => s.timestamp.isAfter(cutoff)).toList();
  }

  List<EmergencyClick> get sosLast7d {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return sosClicks.where((s) => s.timestamp.isAfter(cutoff)).toList();
  }

  /// Average mood score over last 14 days (1.0-5.0). Defaults to 3.0 if no data.
  double get avgMood14d {
    final moods = moodLast14d;
    if (moods.isEmpty) return 3.0;
    final total = moods.fold(0, (sum, m) => sum + MoodScoreMapper.toScore(m));
    return total / moods.length;
  }

  /// Ritual completion rate over last 7 days (0.0-1.0)
  double get ritualRate7d {
    if (totalTaskSlotsPerDay <= 0) return 0.0;
    final maxPossible = totalTaskSlotsPerDay * 7;
    return (completedTasksCount7d / maxPossible).clamp(0.0, 1.0);
  }

  /// Ritual completion rate over last 14 days (0.0-1.0)
  double get ritualRate14d {
    if (totalTaskSlotsPerDay <= 0) return 0.0;
    final maxPossible = totalTaskSlotsPerDay * 14;
    return (completedTasksCount14d / maxPossible).clamp(0.0, 1.0);
  }
}
