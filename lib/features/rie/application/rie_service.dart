import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../data/rie_repository.dart';
import '../domain/models/rie_snapshot.dart';
import '../domain/models/healing_score.dart';
import '../application/rie_input_data.dart';
import '../application/engines/recovery_stage_engine.dart';
import '../application/engines/healing_score_engine.dart';
import '../application/engines/insights_generator.dart';
import '../application/rie_achievement_engine.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/app_user.dart';
import '../../mood/data/mood_repository.dart';
import '../../journal/data/journal_repository.dart';
import '../../emergency/domain/emergency_click.dart';
import '../../notifications/data/notification_service.dart';

enum RIETrigger {
  moodLogged,
  journalCreated,
  ritualCompleted,
  sosActivated,
  streakChanged;

  String get label {
    switch (this) {
      case RIETrigger.moodLogged: return 'mood_logged';
      case RIETrigger.journalCreated: return 'journal_created';
      case RIETrigger.ritualCompleted: return 'ritual_completed';
      case RIETrigger.sosActivated: return 'sos_activated';
      case RIETrigger.streakChanged: return 'streak_changed';
    }
  }
}

/// Orchestrates the full RIE calculation pipeline.
/// Gathers data, feeds engines, assembles snapshot, persists to Firestore.
///
/// Debounce: Limits recalculation to once per 5 minutes per user to
/// minimize Firestore reads/writes.
class RIEService {
  static const _debounce = Duration(minutes: 5);
  static const _totalTasksPerDay = 6; // Default daily healing tasks count

  final RIERepository _rieRepository;
  final AuthRepository _authRepository;
  final MoodRepository _moodRepository;
  final JournalRepository _journalRepository;
  final FirebaseFirestore _firestore;

  final RecoveryStageEngine _stageEngine;
  final HealingScoreEngine _scoreEngine;
  final InsightsGenerator _insightsGenerator;
  final RIEAchievementEngine _achievementEngine;
  final NotificationService _notificationService;

  // Debounce tracker: uid → last calculation time
  final Map<String, DateTime> _lastCalculated = {};

  RIEService({
    required RIERepository rieRepository,
    required AuthRepository authRepository,
    required MoodRepository moodRepository,
    required JournalRepository journalRepository,
    required FirebaseFirestore firestore,
    required NotificationService notificationService,
    RecoveryStageEngine? stageEngine,
    HealingScoreEngine? scoreEngine,
    InsightsGenerator? insightsGenerator,
  })  : _rieRepository = rieRepository,
        _authRepository = authRepository,
        _moodRepository = moodRepository,
        _journalRepository = journalRepository,
        _firestore = firestore,
        _stageEngine = stageEngine ?? RecoveryStageEngine(),
        _scoreEngine = scoreEngine ?? HealingScoreEngine(),
        _insightsGenerator = insightsGenerator ?? InsightsGenerator(),
        _achievementEngine = RIEAchievementEngine(firestore: firestore),
        _notificationService = notificationService;

  /// Recalculate RIE if debounce window has passed. Returns null if debounced.
  Future<RIESnapshot?> maybeRecalculate(
    String uid,
    RIETrigger trigger,
  ) async {
    final lastCalc = _lastCalculated[uid];
    if (lastCalc != null &&
        DateTime.now().difference(lastCalc) < _debounce) {
      return null; // Debounced — too soon
    }
    return _recalculate(uid, trigger);
  }

  /// Force recalculation bypassing debounce (e.g., app start)
  Future<RIESnapshot> forceRecalculate(
    String uid,
    RIETrigger trigger,
  ) async {
    return _recalculate(uid, trigger);
  }

  /// Fetch the latest cached snapshot without recalculating
  Future<RIESnapshot?> getLatestSnapshot(String uid) =>
      _rieRepository.getLatestSnapshot(uid);

  // ── Private: Full Recalculation Pipeline ─────────────────────────────────

  Future<RIESnapshot> _recalculate(String uid, RIETrigger trigger) async {
    _lastCalculated[uid] = DateTime.now();

    // 1. Gather all input data
    final inputData = await _gatherInputData(uid);

    // 2. Run all engines
    final stageResult = _stageEngine.calculate(inputData);
    final scoreResult = _scoreEngine.calculate(inputData);
    final insights = _insightsGenerator.generate(
      stageResult: stageResult,
      scoreResult: scoreResult,
      input: inputData,
    );

    // 3. Assemble snapshot
    final snapshot = RIESnapshot(
      calculatedAt: DateTime.now(),
      triggerEvent: trigger.label,
      recoveryStage: stageResult,
      healingScore: scoreResult,
      insights: insights,
    );

    // 4. Persist to Firestore
    final previousSnapshot = inputData.previousSnapshot;
    await _rieRepository.saveSnapshot(uid, snapshot);

    // 5. Check & unlock achievements (fire-and-forget, no await needed in hot path)
    _achievementEngine.checkAndUnlock(
      uid: uid,
      current: snapshot,
      previous: previousSnapshot,
    ).ignore();

    // 6. Schedule RIE-powered notifications (non-blocking)
    _scheduleRIENotifications(snapshot);

    return snapshot;
  }

  /// Schedule contextual notifications based on current snapshot.
  void _scheduleRIENotifications(RIESnapshot snapshot) {
    try {
      final trend = snapshot.healingScore.trend;
      final momentum = HealingMomentum.compute(
        weeklyDelta: snapshot.healingScore.weeklyDelta,
        ritualScore: snapshot.healingScore.breakdown.ritualScore,
      );
      _notificationService.scheduleRIENotifications(
        trend: trend,
        momentum: momentum,
        stage: snapshot.recoveryStage.stage,
      );
    } catch (_) {}
  }

  // ── Private: Data Gathering ───────────────────────────────────────────────

  Future<RIEInputData> _gatherInputData(String uid) async {
    // Fetch in parallel where possible
    final results = await Future.wait([
      _authRepository.getAppUser(uid),
      _moodRepository.getMoodHistory(uid),
      _getCompletedTasksCount(uid, 7),
      _getCompletedTasksCount(uid, 14),
      _getSOSClicks(uid),
      _getCoachMessages7d(uid),
      _rieRepository.getLatestSnapshot(uid), // Previous snapshot for delta
    ]);

    final user = results[0] as AppUser?;
    final moods = results[1] as List;
    final tasks7d = results[2] as int;
    final tasks14d = results[3] as int;
    final sosClicks = results[4] as List;
    final coachMessages = results[5] as int;
    final previousSnapshot = results[6] as RIESnapshot?;

    // Journals are Hive-local (synchronous after box is open)
    final journals = _journalRepository.getLocalJournals();

    return RIEInputData(
      user: user!,
      moodHistory: List.from(moods),
      journals: List.from(journals),
      completedTasksCount7d: tasks7d,
      completedTasksCount14d: tasks14d,
      totalTaskSlotsPerDay: _totalTasksPerDay,
      sosClicks: List<EmergencyClick>.from(sosClicks),
      coachMessages7d: coachMessages,
      previousSnapshot: previousSnapshot,
    );
  }

  Future<int> _getCompletedTasksCount(String uid, int days) async {
    int count = 0;
    final now = DateTime.now();
    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      try {
        final doc = await _firestore
            .collection('users')
            .doc(uid)
            .collection('tasks')
            .doc(dateStr)
            .get();
        if (doc.exists && doc.data() != null) {
          final ids = doc.data()!['completedTaskIds'] as List<dynamic>? ?? [];
          count += ids.length;
        }
      } catch (_) {
        // Fail silently for individual date reads
      }
    }
    return count;
  }

  Future<List<EmergencyClick>> _getSOSClicks(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('emergency_clicks')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();
      return snapshot.docs
          .map((doc) => EmergencyClick.fromJson(doc.data()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<int> _getCoachMessages7d(String uid) async {
    try {
      int total = 0;
      final now = DateTime.now();
      for (int i = 0; i < 7; i++) {
        final date = now.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(date);
        final docId = '${uid}_$dateStr';
        final doc = await _firestore
            .collection('coach_usage')
            .doc(docId)
            .get();
        if (doc.exists && doc.data() != null) {
          total += (doc.data()!['messagesToday'] as int? ?? 0);
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }
}
