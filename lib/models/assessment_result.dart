import 'assessment.dart';
import 'topic_performance.dart';

enum SkillLevel {
  beginner,
  intermediate,
  advanced;

  String get displayName {
    switch (this) {
      case SkillLevel.beginner:
        return 'Beginner';
      case SkillLevel.intermediate:
        return 'Intermediate';
      case SkillLevel.advanced:
        return 'Advanced';
    }
  }

  String get badgeDescription {
    switch (this) {
      case SkillLevel.beginner:
        return 'Starting foundations & core principles';
      case SkillLevel.intermediate:
        return 'Solid conceptual understanding & practical skills';
      case SkillLevel.advanced:
        return 'Deep architectural & problem-solving mastery';
    }
  }
}

class DifficultyPerformance {
  final int totalQuestions;
  final int correctQuestions;
  final int totalPoints;
  final int earnedPoints;
  final double percentage;

  const DifficultyPerformance({
    required this.totalQuestions,
    required this.correctQuestions,
    required this.totalPoints,
    required this.earnedPoints,
    required this.percentage,
  });

  Map<String, dynamic> toMap() {
    return {
      'totalQuestions': totalQuestions,
      'correctQuestions': correctQuestions,
      'totalPoints': totalPoints,
      'earnedPoints': earnedPoints,
      'percentage': percentage,
    };
  }

  factory DifficultyPerformance.fromMap(Map<String, dynamic> map) {
    return DifficultyPerformance(
      totalQuestions: map['totalQuestions'] as int,
      correctQuestions: map['correctQuestions'] as int,
      totalPoints: map['totalPoints'] as int,
      earnedPoints: map['earnedPoints'] as int,
      percentage: (map['percentage'] as num).toDouble(),
    );
  }
}

class AssessmentResult {
  final String id;
  final String skillTitle;
  final String skillCategory;
  final DateTime completedAt;
  final int totalPoints;
  final int earnedPoints;
  final double percentage;
  final SkillLevel level;
  final DifficultyPerformance easyPerformance;
  final DifficultyPerformance mediumPerformance;
  final DifficultyPerformance hardPerformance;
  final List<TopicPerformance> topicPerformances;
  final List<String> strongTopics;
  final List<String> moderateTopics;
  final List<String> weakTopics;
  final List<String> recommendedNextSteps;
  final UserBasicInfo? basicInfo;

  const AssessmentResult({
    required this.id,
    required this.skillTitle,
    required this.skillCategory,
    required this.completedAt,
    required this.totalPoints,
    required this.earnedPoints,
    required this.percentage,
    required this.level,
    required this.easyPerformance,
    required this.mediumPerformance,
    required this.hardPerformance,
    required this.topicPerformances,
    required this.strongTopics,
    required this.moderateTopics,
    required this.weakTopics,
    required this.recommendedNextSteps,
    this.basicInfo,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'skillTitle': skillTitle,
      'skillCategory': skillCategory,
      'completedAt': completedAt.toIso8601String(),
      'totalPoints': totalPoints,
      'earnedPoints': earnedPoints,
      'percentage': percentage,
      'level': level.name,
      'easyPerformance': easyPerformance.toMap(),
      'mediumPerformance': mediumPerformance.toMap(),
      'hardPerformance': hardPerformance.toMap(),
      'topicPerformances': topicPerformances.map((t) => t.toMap()).toList(),
      'strongTopics': strongTopics,
      'moderateTopics': moderateTopics,
      'weakTopics': weakTopics,
      'recommendedNextSteps': recommendedNextSteps,
      'basicInfo': basicInfo?.toMap(),
    };
  }

  factory AssessmentResult.fromMap(Map<String, dynamic> map) {
    return AssessmentResult(
      id: map['id'] as String,
      skillTitle: map['skillTitle'] as String,
      skillCategory: map['skillCategory'] as String? ?? 'General',
      completedAt: DateTime.parse(map['completedAt'] as String),
      totalPoints: map['totalPoints'] as int,
      earnedPoints: map['earnedPoints'] as int,
      percentage: (map['percentage'] as num).toDouble(),
      level: SkillLevel.values.firstWhere(
        (l) => l.name == map['level'],
        orElse: () => SkillLevel.beginner,
      ),
      easyPerformance: DifficultyPerformance.fromMap(
        map['easyPerformance'] as Map<String, dynamic>,
      ),
      mediumPerformance: DifficultyPerformance.fromMap(
        map['mediumPerformance'] as Map<String, dynamic>,
      ),
      hardPerformance: DifficultyPerformance.fromMap(
        map['hardPerformance'] as Map<String, dynamic>,
      ),
      topicPerformances: (map['topicPerformances'] as List)
          .map((item) => TopicPerformance.fromMap(item as Map<String, dynamic>))
          .toList(),
      strongTopics: List<String>.from(map['strongTopics'] as List),
      moderateTopics: List<String>.from(map['moderateTopics'] as List),
      weakTopics: List<String>.from(map['weakTopics'] as List),
      recommendedNextSteps: List<String>.from(map['recommendedNextSteps'] as List),
      basicInfo: map['basicInfo'] != null
          ? UserBasicInfo.fromMap(map['basicInfo'] as Map<String, dynamic>)
          : null,
    );
  }
}
