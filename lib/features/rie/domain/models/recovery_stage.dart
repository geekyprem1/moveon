import 'package:flutter/material.dart';

enum RecoveryStage {
  shock,
  withdrawal,
  rumination,
  acceptance,
  rebuilding,
  freedom;

  String get displayName {
    switch (this) {
      case RecoveryStage.shock: return 'Shock';
      case RecoveryStage.withdrawal: return 'Withdrawal';
      case RecoveryStage.rumination: return 'Rumination';
      case RecoveryStage.acceptance: return 'Acceptance';
      case RecoveryStage.rebuilding: return 'Rebuilding';
      case RecoveryStage.freedom: return 'Freedom';
    }
  }

  int get stageIndex {
    switch (this) {
      case RecoveryStage.shock: return 1;
      case RecoveryStage.withdrawal: return 2;
      case RecoveryStage.rumination: return 3;
      case RecoveryStage.acceptance: return 4;
      case RecoveryStage.rebuilding: return 5;
      case RecoveryStage.freedom: return 6;
    }
  }

  String get emoji {
    switch (this) {
      case RecoveryStage.shock: return '😶\u200d🌫️';
      case RecoveryStage.withdrawal: return '🌧️';
      case RecoveryStage.rumination: return '💭';
      case RecoveryStage.acceptance: return '🌤️';
      case RecoveryStage.rebuilding: return '🌱';
      case RecoveryStage.freedom: return '🦋';
    }
  }

  Color get stageColor {
    switch (this) {
      case RecoveryStage.shock: return const Color(0xFF7B61FF);
      case RecoveryStage.withdrawal: return const Color(0xFF5B7CFF);
      case RecoveryStage.rumination: return const Color(0xFF4BACD9);
      case RecoveryStage.acceptance: return const Color(0xFF47B89B);
      case RecoveryStage.rebuilding: return const Color(0xFF6BBF6A);
      case RecoveryStage.freedom: return const Color(0xFFE8A838);
    }
  }

  static RecoveryStage fromString(String value) {
    return RecoveryStage.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RecoveryStage.withdrawal,
    );
  }
}

class RecoveryStageResult {
  final RecoveryStage stage;
  final double confidence; // 0.0 - 1.0
  final String explanation;
  final int stageIndex; // 1-6

  const RecoveryStageResult({
    required this.stage,
    required this.confidence,
    required this.explanation,
    required this.stageIndex,
  });

  Map<String, dynamic> toJson() => {
    'stage': stage.name,
    'stageIndex': stageIndex,
    'confidence': confidence,
    'explanation': explanation,
  };

  factory RecoveryStageResult.fromJson(Map<String, dynamic> json) {
    final stage = RecoveryStage.fromString(json['stage'] as String? ?? 'withdrawal');
    return RecoveryStageResult(
      stage: stage,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.5,
      explanation: json['explanation'] as String? ?? '',
      stageIndex: json['stageIndex'] as int? ?? stage.stageIndex,
    );
  }
}
