enum TopicMastery {
  strong,
  moderate,
  needsImprovement;

  String get displayName {
    switch (this) {
      case TopicMastery.strong:
        return 'Strong';
      case TopicMastery.moderate:
        return 'Moderate';
      case TopicMastery.needsImprovement:
        return 'Needs Improvement';
    }
  }
}

class TopicPerformance {
  final String topic;
  final int totalQuestions;
  final int correctQuestions;
  final double percentage;
  final TopicMastery mastery;

  const TopicPerformance({
    required this.topic,
    required this.totalQuestions,
    required this.correctQuestions,
    required this.percentage,
    required this.mastery,
  });

  Map<String, dynamic> toMap() {
    return {
      'topic': topic,
      'totalQuestions': totalQuestions,
      'correctQuestions': correctQuestions,
      'percentage': percentage,
      'mastery': mastery.name,
    };
  }

  factory TopicPerformance.fromMap(Map<String, dynamic> map) {
    return TopicPerformance(
      topic: map['topic'] as String,
      totalQuestions: map['totalQuestions'] as int,
      correctQuestions: map['correctQuestions'] as int,
      percentage: (map['percentage'] as num).toDouble(),
      mastery: TopicMastery.values.firstWhere(
        (m) => m.name == map['mastery'],
        orElse: () => TopicMastery.moderate,
      ),
    );
  }
}
