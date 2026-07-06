import '../rie_input_data.dart';
import '../../domain/models/recovery_stage.dart';
import '../../domain/models/healing_score.dart';
import '../../domain/models/rie_insight.dart';

/// Converts engine outputs into human-readable emotional insights.
/// Always returns exactly 3 insights, sorted by priority.
class InsightsGenerator {
  List<RIEInsight> generate({
    required RecoveryStageResult stageResult,
    required HealingScoreResult scoreResult,
    required RIEInputData input,
  }) {
    final candidates = <RIEInsight>[];

    // ── 1. Stage Transition or Status Insight ────────────────────────────
    final prevStageStr = input.previousSnapshot?.recoveryStage.stage.name;
    final prevStage = prevStageStr != null
        ? RecoveryStage.fromString(prevStageStr)
        : null;

    if (prevStage != null &&
        prevStage != stageResult.stage &&
        stageResult.stage.stageIndex > prevStage.stageIndex) {
      // Forward stage transition
      candidates.add(RIEInsight(
        type: InsightType.stageTransition,
        text:
            'You are moving from ${prevStage.displayName} toward ${stageResult.stage.displayName}. That is real progress.',
        iconName: 'trending_up',
        priority: 1,
      ));
    } else {
      candidates.add(RIEInsight(
        type: InsightType.stageTransition,
        text:
            'You are in the ${stageResult.stage.displayName} stage. ${stageResult.explanation}',
        iconName: 'psychology',
        priority: 2,
      ));
    }

    // ── 2. Healing Score Change Insight ──────────────────────────────────
    final delta = scoreResult.weeklyDelta;
    if (delta > 0) {
      candidates.add(RIEInsight(
        type: InsightType.scoreChange,
        text:
            'Your healing score improved by $delta point${delta != 1 ? 's' : ''} this week. Your effort is paying off.',
        iconName: 'star',
        priority: 1,
      ));
    } else if (delta < 0) {
      final absDelta = delta.abs();
      candidates.add(RIEInsight(
        type: InsightType.scoreChange,
        text:
            'Your healing score dipped by $absDelta point${absDelta != 1 ? 's' : ''}. Dips are part of recovery — be kind to yourself.',
        iconName: 'favorite',
        priority: 2,
      ));
    } else {
      candidates.add(RIEInsight(
        type: InsightType.scoreChange,
        text:
            'Your healing score is steady at ${scoreResult.score}. Consistency is a form of strength.',
        iconName: 'horizontal_rule',
        priority: 3,
      ));
    }

    // ── 3. Momentum Insight ───────────────────────────────────────────────
    if (scoreResult.trend == HealingTrend.improving) {
      candidates.add(RIEInsight(
        type: InsightType.momentumIncrease,
        text: 'Your recovery momentum is increasing. Keep going — you are building something real.',
        iconName: 'rocket_launch',
        priority: 2,
      ));
    }

    // ── 4. Journal Benefit Insight ────────────────────────────────────────
    final journalCount = input.journalsLast7d.length;
    final avgMood = input.avgMood14d;
    if (journalCount >= 3 && avgMood >= 2.8) {
      candidates.add(RIEInsight(
        type: InsightType.journalBenefit,
        text: 'Journaling appears to support your mood. Writing regularly seems to be helping you process and heal.',
        iconName: 'book',
        priority: 3,
      ));
    } else if (journalCount < 2) {
      candidates.add(RIEInsight(
        type: InsightType.journalBenefit,
        text: 'Opening your journal — even for 5 minutes — can shift your emotional state. Try writing something today.',
        iconName: 'edit_note',
        priority: 4,
      ));
    }

    // ── 5. Streak Milestone Insight ───────────────────────────────────────
    final streak = input.streakDays;
    const milestones = [7, 14, 21, 30, 60, 90, 120, 180, 365];
    if (milestones.contains(streak)) {
      candidates.add(RIEInsight(
        type: InsightType.streakMilestone,
        text:
            '$streak days of no contact. That is a significant milestone. You showed up for yourself every single day.',
        iconName: 'emoji_events',
        priority: 1,
      ));
    } else if (streak >= 7) {
      candidates.add(RIEInsight(
        type: InsightType.streakMilestone,
        text:
            '$streak days strong. Your consistency is quietly building the foundation of your emotional freedom.',
        iconName: 'local_fire_department',
        priority: 3,
      ));
    }

    // ── 6. Ritual Discipline Insight ──────────────────────────────────────
    final ritualRate = input.ritualRate7d;
    if (ritualRate >= 0.7) {
      candidates.add(RIEInsight(
        type: InsightType.ritualImpact,
        text: 'Your healing rituals are consistent this week. Structure and routine are powerful tools for emotional recovery.',
        iconName: 'spa',
        priority: 3,
      ));
    }

    // Sort by priority and return top 3
    candidates.sort((a, b) => a.priority.compareTo(b.priority));
    return candidates.take(3).toList();
  }
}
