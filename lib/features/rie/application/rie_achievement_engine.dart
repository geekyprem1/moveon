import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/models/rie_snapshot.dart';
import '../domain/models/rie_achievement.dart';
import '../domain/models/recovery_stage.dart';
import '../domain/models/healing_score.dart';

/// Checks which achievements the user has newly unlocked after a RIE recalculation.
/// Persists new achievements to Firestore at: users/{uid}/rie_achievements/{id}
class RIEAchievementEngine {
  final FirebaseFirestore _firestore;

  RIEAchievementEngine({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Check for newly unlocked achievements. Returns list of newly unlocked achievements.
  Future<List<RIEAchievement>> checkAndUnlock({
    required String uid,
    required RIESnapshot current,
    required RIESnapshot? previous,
  }) async {
    final newAchievements = <RIEAchievement>[];

    // Load already-unlocked achievement IDs from Firestore
    final existing = await _getUnlockedIds(uid);

    // Evaluate which achievements should be unlocked now
    final candidates = _evaluate(current: current, previous: previous);

    for (final type in candidates) {
      if (!existing.contains(type.id)) {
        final achievement = RIEAchievement(
          type: type,
          unlockedAt: DateTime.now(),
        );
        await _saveAchievement(uid, achievement);
        newAchievements.add(achievement);
      }
    }

    return newAchievements;
  }

  // ── Evaluation Logic ─────────────────────────────────────────────────────

  List<AchievementType> _evaluate({
    required RIESnapshot current,
    required RIESnapshot? previous,
  }) {
    final unlocked = <AchievementType>[];
    final currentStage = current.recoveryStage.stage;
    final currentScore = current.healingScore.score;
    final previousStage = previous?.recoveryStage.stage;
    final previousScore = previous?.healingScore.score ?? currentScore;
    final momentum = HealingMomentum.compute(
      weeklyDelta: current.healingScore.weeklyDelta,
      ritualScore: current.healingScore.breakdown.ritualScore,
    );

    // 1. First Stage Transition (stage index increased)
    if (previousStage != null &&
        currentStage.stageIndex > previousStage.stageIndex) {
      unlocked.add(AchievementType.firstStageTransition);
    }

    // 2. Score increased by 10+ points in one recalculation
    if (currentScore - previousScore >= 10) {
      unlocked.add(AchievementType.scoreTenIncrease);
    }

    // 3. Momentum Rising first time
    if (momentum == HealingMomentum.rising) {
      unlocked.add(AchievementType.momentumRising);
    }

    // 4. Acceptance stage reached (or beyond)
    if (currentStage == RecoveryStage.acceptance ||
        currentStage.stageIndex > RecoveryStage.acceptance.stageIndex) {
      unlocked.add(AchievementType.acceptanceReached);
    }

    // 5. Rebuilding stage reached (or beyond)
    if (currentStage == RecoveryStage.rebuilding ||
        currentStage.stageIndex > RecoveryStage.rebuilding.stageIndex) {
      unlocked.add(AchievementType.rebuildingReached);
    }

    // 6. Freedom stage reached
    if (currentStage == RecoveryStage.freedom) {
      unlocked.add(AchievementType.freedomReached);
    }

    // 7. 7-Day Healer: healing score >= 30
    if (currentScore >= 30) {
      unlocked.add(AchievementType.sevenDayHealer);
    }

    return unlocked;
  }

  // ── Firestore Helpers ────────────────────────────────────────────────────

  Future<Set<String>> _getUnlockedIds(String uid) async {
    try {
      final snap = await _firestore
          .collection('users')
          .doc(uid)
          .collection('rie_achievements')
          .get();
      return snap.docs.map((d) => d.id).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAchievement(String uid, RIEAchievement achievement) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('rie_achievements')
          .doc(achievement.type.id)
          .set(achievement.toJson());
    } catch (_) {}
  }
}
