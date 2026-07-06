import '../rie_input_data.dart';
import '../../domain/models/recovery_stage.dart';

/// Determines the user's current emotional recovery stage using a
/// signal-based scoring algorithm grounded in attachment theory.
///
/// Stages (in order): Shock → Withdrawal → Rumination → Acceptance → Rebuilding → Freedom
class RecoveryStageEngine {
  RecoveryStageResult calculate(RIEInputData input) {
    final avgMood = input.avgMood14d;
    final sosCount = input.sosLast14d.length;
    final streakDays = input.streakDays;
    final journalCount7d = input.journalsLast7d.length;
    final ritualRate = input.ritualRate7d;
    final daysPostBreakup = input.daysPostBreakup;

    // Calculate signal for each stage (0.0 - 1.0 each)
    final signals = <RecoveryStage, double>{
      RecoveryStage.shock: _shockSignal(avgMood, daysPostBreakup, sosCount),
      RecoveryStage.withdrawal: _withdrawalSignal(avgMood, sosCount, streakDays),
      RecoveryStage.rumination: _ruminationSignal(avgMood, journalCount7d, streakDays, sosCount),
      RecoveryStage.acceptance: _acceptanceSignal(avgMood, sosCount, streakDays, ritualRate),
      RecoveryStage.rebuilding: _rebuildingSignal(avgMood, ritualRate, streakDays, journalCount7d),
      RecoveryStage.freedom: _freedomSignal(avgMood, streakDays, sosCount),
    };

    // Find the dominant stage
    final maxEntry = signals.entries.reduce((a, b) => a.value > b.value ? a : b);
    final stage = maxEntry.key;
    final maxSignal = maxEntry.value;

    // Confidence = dominant signal / sum of all signals
    final totalSignal = signals.values.fold(0.0, (sum, v) => sum + v);
    final confidence = totalSignal > 0
        ? (maxSignal / totalSignal).clamp(0.0, 1.0)
        : 0.5;

    return RecoveryStageResult(
      stage: stage,
      confidence: confidence,
      explanation: _buildExplanation(stage, avgMood, streakDays, sosCount, ritualRate),
      stageIndex: stage.stageIndex,
    );
  }

  // ── Stage Signal Functions ────────────────────────────────────────────────

  double _shockSignal(double avgMood, int daysPostBreakup, int sosCount) {
    double score = 0.0;
    if (daysPostBreakup <= 7 && avgMood <= 2.0) score += 0.6;
    if (daysPostBreakup <= 14 && avgMood <= 1.5) score += 0.3;
    if (sosCount >= 3 && daysPostBreakup <= 14) score += 0.1;
    return score.clamp(0.0, 1.0);
  }

  double _withdrawalSignal(double avgMood, int sosCount, int streakDays) {
    double score = 0.0;
    if (avgMood < 2.5) { score += 0.35; }
    if (sosCount >= 4) { score += 0.30; }
    else if (sosCount >= 2) { score += 0.15; }
    if (streakDays < 14) { score += 0.20; }
    if (avgMood < 2.0) { score += 0.15; } // Extra weight for very low mood
    return score.clamp(0.0, 1.0);
  }

  double _ruminationSignal(
    double avgMood, int journalCount7d, int streakDays, int sosCount) {
    double score = 0.0;
    // Heavy journaling = active processing (rumination signal)
    if (journalCount7d >= 5) { score += 0.30; }
    else if (journalCount7d >= 3) { score += 0.20; }
    // Medium mood range is classic rumination territory
    if (avgMood >= 1.8 && avgMood <= 3.2) { score += 0.30; }
    // Medium streak length
    if (streakDays >= 7 && streakDays < 30) { score += 0.25; }
    if (sosCount >= 1 && sosCount < 4) { score += 0.15; }
    return score.clamp(0.0, 1.0);
  }

  double _acceptanceSignal(
    double avgMood, int sosCount, int streakDays, double ritualRate) {
    double score = 0.0;
    if (avgMood >= 2.8) score += 0.30;
    if (sosCount <= 1) score += 0.25;
    if (streakDays >= 14) score += 0.25;
    if (ritualRate >= 0.3) score += 0.20;
    return score.clamp(0.0, 1.0);
  }

  double _rebuildingSignal(
    double avgMood, double ritualRate, int streakDays, int journalCount7d) {
    double score = 0.0;
    if (ritualRate >= 0.6) { score += 0.35; }
    else if (ritualRate >= 0.4) { score += 0.15; }
    if (avgMood >= 3.2) { score += 0.30; }
    if (streakDays >= 30) { score += 0.25; }
    if (journalCount7d >= 2) { score += 0.10; }
    return score.clamp(0.0, 1.0);
  }

  double _freedomSignal(double avgMood, int streakDays, int sosCount) {
    double score = 0.0;
    if (avgMood >= 3.8) score += 0.40;
    if (streakDays >= 60) score += 0.35;
    if (sosCount == 0) score += 0.25;
    return score.clamp(0.0, 1.0);
  }

  // ── Explanation Builder ───────────────────────────────────────────────────

  String _buildExplanation(
    RecoveryStage stage,
    double avgMood,
    int streakDays,
    int sosCount,
    double ritualRate,
  ) {
    switch (stage) {
      case RecoveryStage.shock:
        return 'You are in the early shock phase. Your emotions are still raw and intense — this is completely normal. Be gentle with yourself right now.';
      case RecoveryStage.withdrawal:
        return 'You are experiencing withdrawal. The absence of your former partner is still deeply felt. Your feelings are valid. One day at a time.';
      case RecoveryStage.rumination:
        return 'You are processing and reflecting deeply. This is natural — your mind is working through the experience and beginning to build understanding.';
      case RecoveryStage.acceptance:
        return 'You are moving into acceptance. The pain is becoming more manageable and you are beginning to see a path forward. You are growing.';
      case RecoveryStage.rebuilding:
        return 'You are actively rebuilding your life. Your consistent rituals and daily effort are showing up in your recovery. Keep going — you are strong.';
      case RecoveryStage.freedom:
        return 'You are approaching emotional freedom. The relationship no longer defines your emotional state and you are reclaiming your life fully. You did it.';
    }
  }
}
