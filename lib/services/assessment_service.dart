import 'package:flutter/foundation.dart';
import '../models/assessment.dart';
import '../models/assessment_result.dart';
import '../models/question.dart';
import '../repositories/assessment_repository.dart';
import 'assessment_scoring_service.dart';

import 'api_service.dart';
import 'course_tracking_service.dart';

class AssessmentService {
  AssessmentService._internal();
  static final AssessmentService instance = AssessmentService._internal();

  final AssessmentRepository _repository = AssessmentRepository.instance;

  ValueNotifier<List<AssessmentResult>> get historyNotifier => _repository.historyNotifier;
  List<AssessmentResult> get history => _repository.history;

  Assessment getAssessment(
    String skillTitle,
    String skillCategory, {
    int questionCount = 20,
  }) {
    return _repository.getAssessmentForSkill(
      skillTitle,
      skillCategory,
      questionCount: questionCount,
    );
  }

  /// Fetches the 35-MCQ bank from Render / TiDB Cloud and samples non-repeating questions.
  /// Falls back cleanly to local AssessmentRepository if offline or unseeded.
  Future<Assessment> getAssessmentAsync(
    String skillTitle,
    String skillCategory, {
    int questionCount = 15,
  }) async {
    final remoteRows = await ApiService.instance.fetchAssessmentQuestions(skillTitle);
    if (remoteRows != null && remoteRows.length >= questionCount) {
      final bank = remoteRows.map((row) {
        final diffRaw = (row['difficulty'] as String? ?? 'easy').toLowerCase();
        final diff = diffRaw == 'hard'
            ? QuestionDifficulty.hard
            : (diffRaw == 'medium'
                ? QuestionDifficulty.medium
                : QuestionDifficulty.easy);
        final opts = (row['options'] as List? ?? const [])
            .map((e) => e.toString())
            .toList();
        return Question(
          id: 'db_${row['id']}',
          question: (row['question'] as String?) ?? '',
          options: opts.length == 4 ? opts : const ['A', 'B', 'C', 'D'],
          correctOptionIndex: ((row['correctOptionIndex'] as num?) ?? 0).toInt(),
          difficulty: diff,
          topic: (row['topic'] as String?) ?? skillTitle,
          explanation: (row['explanation'] as String?) ?? '',
        );
      }).toList();

      return _repository.buildAssessmentFromBank(
        skillTitle: skillTitle,
        skillCategory: skillCategory,
        bank: bank,
        questionCount: questionCount,
      );
    }

    return getAssessment(
      skillTitle,
      skillCategory,
      questionCount: questionCount,
    );
  }

  AssessmentResult? getLatestResultForSkill(String skillTitle) {
    return _repository.getLatestResultForSkill(skillTitle);
  }

  AssessmentResult evaluateAndSave({
    required String assessmentId,
    required String skillTitle,
    required String skillCategory,
    required List<Question> questions,
    required Map<String, int> userAnswers,
    UserBasicInfo? basicInfo,
  }) {
    final result = AssessmentScoringService.calculateResult(
      assessmentId: assessmentId,
      skillTitle: skillTitle,
      skillCategory: skillCategory,
      questions: questions,
      userAnswers: userAnswers,
      basicInfo: basicInfo,
    );

    _repository.saveResult(result);

    // Sync quiz result with enrolled course tracking
    CourseTrackingService.instance.updateQuizResult(
      skillTitle: skillTitle,
      earnedPoints: result.earnedPoints,
      totalPoints: result.totalPoints,
      percentage: result.percentage.toInt(),
      level: result.level.displayName,
    );

    // Persist assessment result to MySQL backend (including difficulty & topic breakdown)
    ApiService.instance.saveAssessmentResult(
      assessmentId: assessmentId,
      title: skillTitle,
      category: skillCategory,
      scorePercentage: result.percentage.toInt(),
      earnedPoints: result.earnedPoints,
      totalPoints: result.totalPoints,
      level: result.level.displayName,
      topicBreakdown: result.topicPerformances.map((t) => t.toMap()).toList(),
      details: result.toMap(),
    );

    return result;
  }

  void clearHistory({bool syncRemote = true}) {
    _repository.clearHistory();
    if (syncRemote) {
      ApiService.instance.clearAssessmentResults();
    }
  }

  void resetInMemory() {
    _repository.resetInMemory();
  }
}
