import 'package:cloud_firestore/cloud_firestore.dart';
import 'recovery_stage.dart';
import 'healing_score.dart';
import 'rie_insight.dart';

class RIESnapshot {
  final DateTime calculatedAt;
  final String triggerEvent;
  final RecoveryStageResult recoveryStage;
  final HealingScoreResult healingScore;
  final List<RIEInsight> insights;

  const RIESnapshot({
    required this.calculatedAt,
    required this.triggerEvent,
    required this.recoveryStage,
    required this.healingScore,
    required this.insights,
  });

  Map<String, dynamic> toJson() => {
    'calculatedAt': Timestamp.fromDate(calculatedAt),
    'triggerEvent': triggerEvent,
    'recoveryStage': recoveryStage.toJson(),
    'healingScore': healingScore.toJson(),
    'insights': insights.map((i) => i.toJson()).toList(),
  };

  factory RIESnapshot.fromJson(Map<String, dynamic> json) {
    DateTime calcAt;
    final raw = json['calculatedAt'];
    if (raw is Timestamp) {
      calcAt = raw.toDate();
    } else if (raw is String) {
      calcAt = DateTime.tryParse(raw) ?? DateTime.now();
    } else {
      calcAt = DateTime.now();
    }

    final insightsRaw = json['insights'] as List<dynamic>? ?? [];

    return RIESnapshot(
      calculatedAt: calcAt,
      triggerEvent: json['triggerEvent'] as String? ?? 'unknown',
      recoveryStage: RecoveryStageResult.fromJson(
        json['recoveryStage'] as Map<String, dynamic>? ?? {},
      ),
      healingScore: HealingScoreResult.fromJson(
        json['healingScore'] as Map<String, dynamic>? ?? {},
      ),
      insights: insightsRaw
          .map((e) => RIEInsight.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.priority.compareTo(b.priority)),
    );
  }
}
