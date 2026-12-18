class RoadmapPhase {
  final int number;
  final String title;
  final String description;
  final List<String> topics;
  final int estimatedHours;
  final bool isCompleted;

  const RoadmapPhase({
    required this.number,
    required this.title,
    required this.description,
    required this.topics,
    this.estimatedHours = 12,
    this.isCompleted = false,
  });

  RoadmapPhase copyWith({
    int? number,
    String? title,
    String? description,
    List<String>? topics,
    int? estimatedHours,
    bool? isCompleted,
  }) {
    return RoadmapPhase(
      number: number ?? this.number,
      title: title ?? this.title,
      description: description ?? this.description,
      topics: topics ?? this.topics,
      estimatedHours: estimatedHours ?? this.estimatedHours,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class EnrolledCourse {
  final String id;
  final String title;
  final String languageName;
  final String category;
  final String description;
  final String difficulty;
  final int totalEstimatedHours;
  final DateTime enrolledAt;
  final List<RoadmapPhase> phases;
  final Set<int> completedPhaseIndices;
  final int? quizScore; // percentage (0-100)
  final int? quizEarnedPoints;
  final int? quizTotalPoints;
  final String? quizLevel;
  final DateTime? quizCompletedAt;
  final bool isActive;

  const EnrolledCourse({
    required this.id,
    required this.title,
    required this.languageName,
    required this.category,
    required this.description,
    this.difficulty = 'Beginner to Advanced',
    this.totalEstimatedHours = 72,
    required this.enrolledAt,
    required this.phases,
    this.completedPhaseIndices = const {},
    this.quizScore,
    this.quizEarnedPoints,
    this.quizTotalPoints,
    this.quizLevel,
    this.quizCompletedAt,
    this.isActive = false,
  });

  int get totalPhases => phases.length;

  int get completedPhasesCount => completedPhaseIndices.length;

  int get progressPercentage {
    if (phases.isEmpty) return 0;
    return ((completedPhaseIndices.length / phases.length) * 100).round();
  }

  bool get isFullyCompleted =>
      phases.isNotEmpty && completedPhaseIndices.length == phases.length;

  /// Line 1 formatted string for Full Progress display after click
  String get line1FullProgress {
    final status = isFullyCompleted
        ? 'Completed'
        : completedPhasesCount > 0
            ? 'In Progress'
            : 'Not Started';
    return 'Full Progress: $completedPhasesCount of $totalPhases milestones completed ($progressPercentage%) • $status';
  }

  /// Line 2 formatted string for Quiz Marks display after click
  String get line2QuizMarks {
    if (quizScore == null && quizEarnedPoints == null) {
      return 'Quiz Marks: Not taken yet (0/20) • Tap to take diagnostic quiz';
    }
    final earned = quizEarnedPoints ?? 0;
    final total = quizTotalPoints ?? 20;
    final pct = quizScore ?? ((earned / total) * 100).round();
    final lvl = quizLevel != null && quizLevel!.isNotEmpty ? ' • Level: $quizLevel' : '';
    final grade = pct >= 80 ? 'Passed with Distinction' : (pct >= 50 ? 'Passed' : 'Needs Review');
    return 'Quiz Marks: $earned/$total ($pct%)$lvl • $grade';
  }

  EnrolledCourse copyWith({
    String? id,
    String? title,
    String? languageName,
    String? category,
    String? description,
    String? difficulty,
    int? totalEstimatedHours,
    DateTime? enrolledAt,
    List<RoadmapPhase>? phases,
    Set<int>? completedPhaseIndices,
    int? quizScore,
    int? quizEarnedPoints,
    int? quizTotalPoints,
    String? quizLevel,
    DateTime? quizCompletedAt,
    bool? isActive,
    bool clearQuiz = false,
  }) {
    return EnrolledCourse(
      id: id ?? this.id,
      title: title ?? this.title,
      languageName: languageName ?? this.languageName,
      category: category ?? this.category,
      description: description ?? this.description,
      difficulty: difficulty ?? this.difficulty,
      totalEstimatedHours: totalEstimatedHours ?? this.totalEstimatedHours,
      enrolledAt: enrolledAt ?? this.enrolledAt,
      phases: phases ?? this.phases,
      completedPhaseIndices: completedPhaseIndices ?? this.completedPhaseIndices,
      quizScore: clearQuiz ? null : (quizScore ?? this.quizScore),
      quizEarnedPoints: clearQuiz ? null : (quizEarnedPoints ?? this.quizEarnedPoints),
      quizTotalPoints: clearQuiz ? null : (quizTotalPoints ?? this.quizTotalPoints),
      quizLevel: clearQuiz ? null : (quizLevel ?? this.quizLevel),
      quizCompletedAt: clearQuiz ? null : (quizCompletedAt ?? this.quizCompletedAt),
      isActive: isActive ?? this.isActive,
    );
  }
}
