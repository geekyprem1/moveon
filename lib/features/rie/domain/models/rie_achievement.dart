import 'package:cloud_firestore/cloud_firestore.dart';

enum AchievementType {
  firstStageTransition,
  scoreTenIncrease,
  momentumRising,
  acceptanceReached,
  rebuildingReached,
  freedomReached,
  sevenDayHealer;

  String get id {
    switch (this) {
      case AchievementType.firstStageTransition: return 'first_stage_transition';
      case AchievementType.scoreTenIncrease: return 'score_10_increase';
      case AchievementType.momentumRising: return 'momentum_rising';
      case AchievementType.acceptanceReached: return 'acceptance_reached';
      case AchievementType.rebuildingReached: return 'rebuilding_reached';
      case AchievementType.freedomReached: return 'freedom_reached';
      case AchievementType.sevenDayHealer: return 'seven_day_healer';
    }
  }

  String get title {
    switch (this) {
      case AchievementType.firstStageTransition: return 'First Step Forward';
      case AchievementType.scoreTenIncrease: return 'Rising Strong';
      case AchievementType.momentumRising: return 'Momentum Rising';
      case AchievementType.acceptanceReached: return 'Finding Peace';
      case AchievementType.rebuildingReached: return 'Rebuilding';
      case AchievementType.freedomReached: return 'You Are Free';
      case AchievementType.sevenDayHealer: return '7-Day Warrior';
    }
  }

  String get description {
    switch (this) {
      case AchievementType.firstStageTransition:
        return 'You moved to a new recovery stage. Every step counts.';
      case AchievementType.scoreTenIncrease:
        return 'Your healing score jumped by 10+ points. Your effort is paying off.';
      case AchievementType.momentumRising:
        return 'Your recovery momentum is building. Something is shifting for you.';
      case AchievementType.acceptanceReached:
        return 'You have reached the Acceptance stage. The pain is becoming wisdom.';
      case AchievementType.rebuildingReached:
        return 'You are rebuilding. Your future is being written right now.';
      case AchievementType.freedomReached:
        return 'You have reached emotional freedom. This is what healing looks like.';
      case AchievementType.sevenDayHealer:
        return 'You maintained a healing score above 30. That is commitment.';
    }
  }

  String get emoji {
    switch (this) {
      case AchievementType.firstStageTransition: return '🌿';
      case AchievementType.scoreTenIncrease: return '⭐';
      case AchievementType.momentumRising: return '🔥';
      case AchievementType.acceptanceReached: return '🌤️';
      case AchievementType.rebuildingReached: return '🌱';
      case AchievementType.freedomReached: return '🦋';
      case AchievementType.sevenDayHealer: return '🛡️';
    }
  }

  static AchievementType? fromId(String id) {
    for (final t in AchievementType.values) {
      if (t.id == id) return t;
    }
    return null;
  }
}

class RIEAchievement {
  final AchievementType type;
  final DateTime unlockedAt;

  const RIEAchievement({
    required this.type,
    required this.unlockedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': type.id,
    'title': type.title,
    'description': type.description,
    'emoji': type.emoji,
    'unlockedAt': Timestamp.fromDate(unlockedAt),
  };

  factory RIEAchievement.fromJson(Map<String, dynamic> json) {
    final type = AchievementType.fromId(json['id'] as String? ?? '');
    DateTime ts;
    final raw = json['unlockedAt'];
    if (raw is Timestamp) {
      ts = raw.toDate();
    } else {
      ts = DateTime.now();
    }
    return RIEAchievement(
      type: type ?? AchievementType.firstStageTransition,
      unlockedAt: ts,
    );
  }
}
