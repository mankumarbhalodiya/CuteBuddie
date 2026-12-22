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

  Map<String, dynamic> toJson() => {
        'number': number,
        'title': title,
        'description': description,
        'topics': topics,
        'estimatedHours': estimatedHours,
        'isCompleted': isCompleted,
      };

  factory RoadmapPhase.fromJson(Map<String, dynamic> json) {
    return RoadmapPhase(
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      topics: ((json['topics'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      estimatedHours: (json['estimatedHours'] as num?)?.toInt() ?? 12,
      isCompleted: json['isCompleted'] == true,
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
  final Set<String> completedTopicKeys;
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
    this.completedTopicKeys = const {},
    this.quizScore,
    this.quizEarnedPoints,
    this.quizTotalPoints,
    this.quizLevel,
    this.quizCompletedAt,
    this.isActive = false,
  });

  int get totalPhases => phases.length;

  int get completedPhasesCount => completedPhaseIndices.length;

  int get totalTopicsCount =>
      phases.fold<int>(0, (sum, p) => sum + p.topics.length);

  bool isTopicCompleted(int phaseIndex, int topicIndex) {
    return completedPhaseIndices.contains(phaseIndex) ||
        completedTopicKeys.contains('$phaseIndex:$topicIndex');
  }

  int completedTopicsInPhase(int phaseIndex) {
    if (phaseIndex < 0 || phaseIndex >= phases.length) return 0;
    final topics = phases[phaseIndex].topics;
    if (completedPhaseIndices.contains(phaseIndex)) return topics.length;
    int count = 0;
    for (int t = 0; t < topics.length; t++) {
      if (completedTopicKeys.contains('$phaseIndex:$t')) count++;
    }
    return count;
  }

  int get completedTopicsCount {
    int count = 0;
    for (int i = 0; i < phases.length; i++) {
      count += completedTopicsInPhase(i);
    }
    return count;
  }

  int get topicProgressPercentage {
    final total = totalTopicsCount;
    if (total == 0) return progressPercentage;
    return ((completedTopicsCount / total) * 100).round();
  }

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
    Set<String>? completedTopicKeys,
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
      completedTopicKeys: completedTopicKeys ?? this.completedTopicKeys,
      quizScore: clearQuiz ? null : (quizScore ?? this.quizScore),
      quizEarnedPoints: clearQuiz ? null : (quizEarnedPoints ?? this.quizEarnedPoints),
      quizTotalPoints: clearQuiz ? null : (quizTotalPoints ?? this.quizTotalPoints),
      quizLevel: clearQuiz ? null : (quizLevel ?? this.quizLevel),
      quizCompletedAt: clearQuiz ? null : (quizCompletedAt ?? this.quizCompletedAt),
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'languageName': languageName,
        'category': category,
        'description': description,
        'difficulty': difficulty,
        'totalEstimatedHours': totalEstimatedHours,
        'enrolledAt': enrolledAt.toIso8601String(),
        'phases': phases.map((p) => p.toJson()).toList(),
        'completedPhaseIndices': completedPhaseIndices.toList(),
        'completedTopicKeys': completedTopicKeys.toList(),
        'quizScore': quizScore,
        'quizEarnedPoints': quizEarnedPoints,
        'quizTotalPoints': quizTotalPoints,
        'quizLevel': quizLevel,
        'quizCompletedAt': quizCompletedAt?.toIso8601String(),
        'isActive': isActive,
      };

  factory EnrolledCourse.fromJson(Map<String, dynamic> json) {
    return EnrolledCourse(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      languageName: (json['languageName'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General',
      description: (json['description'] as String?) ?? '',
      difficulty: (json['difficulty'] as String?) ?? 'Beginner to Advanced',
      totalEstimatedHours: (json['totalEstimatedHours'] as num?)?.toInt() ?? 72,
      enrolledAt: DateTime.tryParse(json['enrolledAt']?.toString() ?? '') ??
          DateTime.now(),
      phases: ((json['phases'] as List?) ?? const [])
          .map((p) => RoadmapPhase.fromJson(Map<String, dynamic>.from(p as Map)))
          .toList(),
      completedPhaseIndices:
          ((json['completedPhaseIndices'] as List?) ?? const [])
              .map((e) => (e as num).toInt())
              .toSet(),
      completedTopicKeys: ((json['completedTopicKeys'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet(),
      quizScore: (json['quizScore'] as num?)?.toInt(),
      quizEarnedPoints: (json['quizEarnedPoints'] as num?)?.toInt(),
      quizTotalPoints: (json['quizTotalPoints'] as num?)?.toInt(),
      quizLevel: json['quizLevel'] as String?,
      quizCompletedAt:
          DateTime.tryParse(json['quizCompletedAt']?.toString() ?? ''),
      isActive: json['isActive'] == true,
    );
  }
}
