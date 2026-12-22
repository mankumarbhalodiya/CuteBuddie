import '../models/assessment.dart';
import '../models/assessment_result.dart';
import '../models/question.dart';
import '../models/topic_performance.dart';

class AssessmentScoringService {
  static const int totalPossiblePoints = 15; // 15 questions @ 1 mark each

  /// Evaluates an assessment attempt given the questions, user answers, and optional basic info.
  static AssessmentResult calculateResult({
    required String assessmentId,
    required String skillTitle,
    required String skillCategory,
    required List<Question> questions,
    required Map<String, int> userAnswers, // questionId -> selectedOptionIndex
    UserBasicInfo? basicInfo,
  }) {
    int easyTotal = 0;
    int easyCorrect = 0;
    int mediumTotal = 0;
    int mediumCorrect = 0;
    int hardTotal = 0;
    int hardCorrect = 0;

    int earnedPoints = 0;

    final Map<String, List<bool>> topicStats = {};

    for (final q in questions) {
      final selected = userAnswers[q.id];
      final isCorrect = selected != null && selected == q.correctOptionIndex;

      // Group by topic
      topicStats.putIfAbsent(q.topic, () => []).add(isCorrect);

      switch (q.difficulty) {
        case QuestionDifficulty.easy:
          easyTotal++;
          if (isCorrect) {
            easyCorrect++;
            earnedPoints += 1;
          }
          break;
        case QuestionDifficulty.medium:
          mediumTotal++;
          if (isCorrect) {
            mediumCorrect++;
            earnedPoints += 1;
          }
          break;
        case QuestionDifficulty.hard:
          hardTotal++;
          if (isCorrect) {
            hardCorrect++;
            earnedPoints += 1;
          }
          break;
      }
    }

    final int totalMarks = questions.isNotEmpty ? questions.length : totalPossiblePoints;
    final double overallPercentage = totalMarks > 0 ? (earnedPoints / totalMarks * 100) : 0.0;

    final easyMaxPoints = easyTotal;
    final mediumMaxPoints = mediumTotal;
    final hardMaxPoints = hardTotal;

    final easyPoints = easyCorrect;
    final mediumPoints = mediumCorrect;
    final hardPoints = hardCorrect;

    final easyPercentage = easyMaxPoints > 0 ? (easyPoints / easyMaxPoints * 100) : 0.0;
    final mediumPercentage = mediumMaxPoints > 0 ? (mediumPoints / mediumMaxPoints * 100) : 0.0;
    final hardPercentage = hardMaxPoints > 0 ? (hardPoints / hardMaxPoints * 100) : 0.0;

    final easyPerf = DifficultyPerformance(
      totalQuestions: easyTotal,
      correctQuestions: easyCorrect,
      totalPoints: easyMaxPoints,
      earnedPoints: easyPoints,
      percentage: easyPercentage,
    );

    final mediumPerf = DifficultyPerformance(
      totalQuestions: mediumTotal,
      correctQuestions: mediumCorrect,
      totalPoints: mediumMaxPoints,
      earnedPoints: mediumPoints,
      percentage: mediumPercentage,
    );

    final hardPerf = DifficultyPerformance(
      totalQuestions: hardTotal,
      correctQuestions: hardCorrect,
      totalPoints: hardMaxPoints,
      earnedPoints: hardPoints,
      percentage: hardPercentage,
    );

    // Calculate Skill Level
    final SkillLevel level = calculateLevel(
      overallPercentage: overallPercentage,
      easyPercentage: easyPercentage,
      mediumPercentage: mediumPercentage,
      hardPercentage: hardPercentage,
    );

    // Topic Performance Analysis
    final List<TopicPerformance> topicPerformances = [];
    final List<String> strongTopics = [];
    final List<String> moderateTopics = [];
    final List<String> weakTopics = [];

    topicStats.forEach((topic, results) {
      final total = results.length;
      final correct = results.where((r) => r).length;
      final pct = (correct / total) * 100;

      final TopicMastery mastery;
      if (pct >= 70.0) {
        mastery = TopicMastery.strong;
        strongTopics.add(topic);
      } else if (pct >= 50.0) {
        mastery = TopicMastery.moderate;
        moderateTopics.add(topic);
      } else {
        mastery = TopicMastery.needsImprovement;
        weakTopics.add(topic);
      }

      topicPerformances.add(
        TopicPerformance(
          topic: topic,
          totalQuestions: total,
          correctQuestions: correct,
          percentage: pct,
          mastery: mastery,
        ),
      );
    });

    // Recommended Next Steps
    final recommendedSteps = _generateRecommendedSteps(
      skillTitle: skillTitle,
      level: level,
      weakTopics: weakTopics,
      moderateTopics: moderateTopics,
    );

    return AssessmentResult(
      id: 'res_${DateTime.now().millisecondsSinceEpoch}',
      skillTitle: skillTitle,
      skillCategory: skillCategory,
      completedAt: DateTime.now(),
      totalPoints: totalMarks,
      earnedPoints: earnedPoints,
      percentage: double.parse(overallPercentage.toStringAsFixed(1)),
      level: level,
      easyPerformance: easyPerf,
      mediumPerformance: mediumPerf,
      hardPerformance: hardPerf,
      topicPerformances: topicPerformances,
      strongTopics: strongTopics,
      moderateTopics: moderateTopics,
      weakTopics: weakTopics,
      recommendedNextSteps: recommendedSteps,
      basicInfo: basicInfo,
    );
  }

  /// Calculates level according to specified rules:
  /// - Beginner: Below 50% OR significant weakness in fundamental/easy concepts (< 50%).
  /// - Intermediate: 50–74% with reasonable understanding of medium-level concepts.
  /// - Advanced: 75%+ AND strong performance on medium/hard questions (medium >= 60% and hard >= 50%).
  static SkillLevel calculateLevel({
    required double overallPercentage,
    required double easyPercentage,
    required double mediumPercentage,
    required double hardPercentage,
  }) {
    // If fundamental / easy concepts are weak, user must be beginner
    if (overallPercentage < 50.0 || easyPercentage < 50.0) {
      return SkillLevel.beginner;
    }

    // Advanced requires >= 75% overall AND solid medium & hard performance
    // Cannot be advanced just by getting easy questions correct
    if (overallPercentage >= 75.0 && mediumPercentage >= 60.0 && hardPercentage >= 50.0) {
      return SkillLevel.advanced;
    }

    return SkillLevel.intermediate;
  }

  static List<String> _generateRecommendedSteps({
    required String skillTitle,
    required SkillLevel level,
    required List<String> weakTopics,
    required List<String> moderateTopics,
  }) {
    final List<String> steps = [];

    if (weakTopics.isNotEmpty) {
      for (final topic in weakTopics.take(2)) {
        steps.add('Strengthen fundamentals in $topic with focused practical drills');
      }
    }

    if (moderateTopics.isNotEmpty) {
      for (final topic in moderateTopics.take(1)) {
        steps.add('Level up $topic through hands-on intermediate mini-projects');
      }
    }

    switch (level) {
      case SkillLevel.beginner:
        steps.add('Complete Phase 1 and 2 of the $skillTitle guided roadmap');
        steps.add('Build small console and utility programs to cement core syntax');
        break;
      case SkillLevel.intermediate:
        steps.add('Dive into Phase 3 & 4: Framework architectures and database design');
        steps.add('Build an end-to-end full-featured capstone application');
        break;
      case SkillLevel.advanced:
        steps.add('Explore advanced system design, concurrency, and performance profiling');
        steps.add('Contribute to open-source $skillTitle packages or lead architecture reviews');
        break;
    }

    return steps.take(4).toList();
  }
}
