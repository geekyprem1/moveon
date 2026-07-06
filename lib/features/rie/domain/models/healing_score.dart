import 'package:flutter/material.dart';

enum HealingTrend {
  improving,
  stable,
  declining;

  String get displayName {
    switch (this) {
      case HealingTrend.improving: return 'Improving';
      case HealingTrend.stable: return 'Stable';
      case HealingTrend.declining: return 'Declining';
    }
  }

  String get emoji {
    switch (this) {
      case HealingTrend.improving: return '↑';
      case HealingTrend.stable: return '→';
      case HealingTrend.declining: return '↓';
    }
  }

  static HealingTrend fromString(String value) {
    return HealingTrend.values.firstWhere(
      (e) => e.name == value,
      orElse: () => HealingTrend.stable,
    );
  }
}

/// Healing Momentum — broader recovery trajectory.
/// Rising: score accelerating upward + ritual consistency.
/// Stable: maintaining current recovery level.
/// Slowing: score declining or ritual consistency dropping.
enum HealingMomentum {
  rising,
  stable,
  slowing;

  String get displayName {
    switch (this) {
      case HealingMomentum.rising: return 'Rising';
      case HealingMomentum.stable: return 'Stable';
      case HealingMomentum.slowing: return 'Slowing';
    }
  }

  String get emoji {
    switch (this) {
      case HealingMomentum.rising: return '🔥';
      case HealingMomentum.stable: return '→';
      case HealingMomentum.slowing: return '↓';
    }
  }

  String get subtitle {
    switch (this) {
      case HealingMomentum.rising: return 'Accelerating';
      case HealingMomentum.stable: return 'Holding steady';
      case HealingMomentum.slowing: return 'Needs attention';
    }
  }

  Color get color {
    switch (this) {
      case HealingMomentum.rising: return const Color(0xFF4CAF7D);
      case HealingMomentum.stable: return const Color(0xFF4BACD9);
      case HealingMomentum.slowing: return const Color(0xFFE57373);
    }
  }

  /// Compute momentum from weekly delta and ritual score.
  static HealingMomentum compute({
    required int weeklyDelta,
    required double ritualScore, // 0–15
  }) {
    if (weeklyDelta >= 5 || (weeklyDelta >= 2 && ritualScore >= 9.0)) {
      return HealingMomentum.rising;
    }
    if (weeklyDelta <= -5 || (weeklyDelta <= -2 && ritualScore < 4.5)) {
      return HealingMomentum.slowing;
    }
    return HealingMomentum.stable;
  }
}

class HealingScoreBreakdown {
  final double streakScore;     // max 35
  final double moodScore;       // max 20
  final double journalScore;    // max 15
  final double ritualScore;     // max 15
  final double coachScore;      // max 10
  final double relapsepenalty;  // min -15, max 0

  const HealingScoreBreakdown({
    required this.streakScore,
    required this.moodScore,
    required this.journalScore,
    required this.ritualScore,
    required this.coachScore,
    required this.relapsepenalty,
  });

  Map<String, dynamic> toJson() => {
    'streakScore': streakScore,
    'moodScore': moodScore,
    'journalScore': journalScore,
    'ritualScore': ritualScore,
    'coachScore': coachScore,
    'relapsepenalty': relapsepenalty,
  };

  factory HealingScoreBreakdown.fromJson(Map<String, dynamic> json) =>
    HealingScoreBreakdown(
      streakScore: (json['streakScore'] as num?)?.toDouble() ?? 0,
      moodScore: (json['moodScore'] as num?)?.toDouble() ?? 0,
      journalScore: (json['journalScore'] as num?)?.toDouble() ?? 0,
      ritualScore: (json['ritualScore'] as num?)?.toDouble() ?? 0,
      coachScore: (json['coachScore'] as num?)?.toDouble() ?? 0,
      relapsepenalty: (json['relapsepenalty'] as num?)?.toDouble() ?? 0,
    );
}

class HealingScoreResult {
  final int score;           // 0-100
  final int previousScore;
  final int weeklyDelta;     // score - previousScore
  final HealingTrend trend;
  final HealingScoreBreakdown breakdown;

  const HealingScoreResult({
    required this.score,
    required this.previousScore,
    required this.weeklyDelta,
    required this.trend,
    required this.breakdown,
  });

  Map<String, dynamic> toJson() => {
    'score': score,
    'previousScore': previousScore,
    'weeklyDelta': weeklyDelta,
    'trend': trend.name,
    'breakdown': breakdown.toJson(),
  };

  factory HealingScoreResult.fromJson(Map<String, dynamic> json) =>
    HealingScoreResult(
      score: json['score'] as int? ?? 0,
      previousScore: json['previousScore'] as int? ?? 0,
      weeklyDelta: json['weeklyDelta'] as int? ?? 0,
      trend: HealingTrend.fromString(json['trend'] as String? ?? 'stable'),
      breakdown: HealingScoreBreakdown.fromJson(
        json['breakdown'] as Map<String, dynamic>? ?? {},
      ),
    );
}
