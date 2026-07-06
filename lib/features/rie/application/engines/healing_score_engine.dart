import '../rie_input_data.dart';
import '../../domain/models/healing_score.dart';

/// Generates a Healing Score (0-100) using a weighted multi-factor formula.
///
/// Weights:
///   No Contact Streak   = 35%
///   Mood Trend          = 20%
///   Journal Consistency = 15%
///   Healing Rituals     = 15%
///   Coach Engagement    = 10%
///   Relapse Penalty     = -15 (when relapse < 7 days ago)
class HealingScoreEngine {
  HealingScoreResult calculate(RIEInputData input) {
    final streak = input.streakDays;
    final avgMood14d = input.avgMood14d;
    final journalCount7d = input.journalsLast7d.length;
    final ritualRate7d = input.ritualRate7d;
    final coachMessages7d = input.coachMessages7d;
    final daysSinceLastRelapse = input.daysSinceLastRelapse;

    // Compute component scores
    final streakScore = _streakScore(streak);
    final moodScore = _moodScore(avgMood14d);
    final journalScore = _journalScore(journalCount7d);
    final ritualScore = _ritualScore(ritualRate7d);
    final coachScore = _coachScore(coachMessages7d);
    final relapsepenalty = _relapsepenalty(daysSinceLastRelapse);

    final rawScore = streakScore + moodScore + journalScore +
        ritualScore + coachScore + relapsepenalty;
    final finalScore = rawScore.round().clamp(0, 100);

    // Delta against previous snapshot
    final previousScore = input.previousSnapshot?.healingScore.score ?? finalScore;
    final weeklyDelta = finalScore - previousScore;

    final trend = weeklyDelta >= 3
        ? HealingTrend.improving
        : weeklyDelta <= -3
            ? HealingTrend.declining
            : HealingTrend.stable;

    return HealingScoreResult(
      score: finalScore,
      previousScore: previousScore,
      weeklyDelta: weeklyDelta,
      trend: trend,
      breakdown: HealingScoreBreakdown(
        streakScore: streakScore,
        moodScore: moodScore,
        journalScore: journalScore,
        ritualScore: ritualScore,
        coachScore: coachScore,
        relapsepenalty: relapsepenalty,
      ),
    );
  }

  // ── Component Score Functions ─────────────────────────────────────────────

  /// Max 35 pts — streak progress toward 90-day freedom milestone
  double _streakScore(int streakDays) =>
      (streakDays / 90.0).clamp(0.0, 1.0) * 35.0;

  /// Max 20 pts — average mood mapped from 1-5 scale to 0-20
  double _moodScore(double avgMood) =>
      ((avgMood - 1.0) / 4.0).clamp(0.0, 1.0) * 20.0;

  /// Max 15 pts — daily journal consistency (goal: 7 entries/week)
  double _journalScore(int journalCount7d) =>
      (journalCount7d / 7.0).clamp(0.0, 1.0) * 15.0;

  /// Max 15 pts — ritual completion rate in last 7 days
  double _ritualScore(double ritualRate7d) =>
      ritualRate7d.clamp(0.0, 1.0) * 15.0;

  /// Max 10 pts — coach engagement (goal: 10+ messages/week)
  double _coachScore(int messages7d) =>
      (messages7d / 10.0).clamp(0.0, 1.0) * 10.0;

  /// -15 pts if relapse within last 7 days
  double _relapsepenalty(int daysSinceLastRelapse) =>
      daysSinceLastRelapse < 7 ? -15.0 : 0.0;
}
