enum InsightType {
  stageTransition,
  scoreChange,
  journalBenefit,
  momentumIncrease,
  streakMilestone,
  ritualImpact,
  coachEngagement,
  general;

  static InsightType fromString(String value) {
    return InsightType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => InsightType.general,
    );
  }
}

class RIEInsight {
  final InsightType type;
  final String text;
  final String iconName;
  final int priority; // 1 = highest

  const RIEInsight({
    required this.type,
    required this.text,
    required this.iconName,
    required this.priority,
  });

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'text': text,
    'iconName': iconName,
    'priority': priority,
  };

  factory RIEInsight.fromJson(Map<String, dynamic> json) => RIEInsight(
    type: InsightType.fromString(json['type'] as String? ?? 'general'),
    text: json['text'] as String? ?? '',
    iconName: json['iconName'] as String? ?? 'info',
    priority: json['priority'] as int? ?? 99,
  );
}
