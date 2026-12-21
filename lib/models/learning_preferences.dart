class LearningPreferences {
  final String dailyLearningTime;
  final String preferredStyle;
  final String primaryGoal;
  final String experienceLevel;

  const LearningPreferences({
    this.dailyLearningTime = '1 hour',
    this.preferredStyle = 'Hands-on Projects',
    this.primaryGoal = 'Become job-ready',
    this.experienceLevel = 'Beginner',
  });

  static const List<String> dailyTimeOptions = [
    '30 minutes',
    '1 hour',
    '2 hours',
    '3+ hours',
  ];

  static const List<String> goalOptions = [
    'Learn the skill',
    'Improve existing skills',
    'Become job-ready',
    'Prepare for interviews',
    'Build projects',
  ];

  static const List<String> experienceOptions = [
    'No experience',
    'Beginner',
    'Some experience',
    'Experienced',
  ];

  static const List<String> styleOptions = [
    'Hands-on Projects',
    'Video & Interactive',
    'Reading & Documentation',
    'Mentorship & Guidance',
  ];

  LearningPreferences copyWith({
    String? dailyLearningTime,
    String? preferredStyle,
    String? primaryGoal,
    String? experienceLevel,
  }) {
    return LearningPreferences(
      dailyLearningTime: dailyLearningTime ?? this.dailyLearningTime,
      preferredStyle: preferredStyle ?? this.preferredStyle,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      experienceLevel: experienceLevel ?? this.experienceLevel,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dailyLearningTime': dailyLearningTime,
      'preferredStyle': preferredStyle,
      'primaryGoal': primaryGoal,
      'experienceLevel': experienceLevel,
    };
  }

  factory LearningPreferences.fromMap(Map<String, dynamic> map) {
    return LearningPreferences(
      dailyLearningTime: map['dailyLearningTime'] as String? ?? '1 hour',
      preferredStyle: map['preferredStyle'] as String? ?? 'Hands-on Projects',
      primaryGoal: map['primaryGoal'] as String? ?? 'Become job-ready',
      experienceLevel: map['experienceLevel'] as String? ?? 'Beginner',
    );
  }
}
