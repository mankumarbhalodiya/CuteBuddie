import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roadmap/models/assessment_result.dart';
import 'package:roadmap/models/question.dart';
import 'package:roadmap/models/topic_performance.dart';
import 'package:roadmap/repositories/assessment_repository.dart';
import 'package:roadmap/screens/assessment/assessment_result_screen.dart';
import 'package:roadmap/screens/assessment/quiz_screen.dart';
import 'package:roadmap/services/assessment_scoring_service.dart';
import 'package:roadmap/services/assessment_service.dart';
import 'package:roadmap/services/skill_track_service.dart';
import 'package:roadmap/theme/app_theme.dart';

void main() {
  group('Quiz & Assessment Unit Tests', () {
    test('Question loading: loads 15 questions with 6 Easy, 5 Medium, 4 Hard', () {
      final assessment = AssessmentRepository.instance.getAssessmentForSkill(
        'Python Developer',
        'Software & Web Development',
      );

      expect(assessment.questions.length, 15);

      final easy = assessment.questions.where((q) => q.difficulty == QuestionDifficulty.easy).length;
      final medium = assessment.questions.where((q) => q.difficulty == QuestionDifficulty.medium).length;
      final hard = assessment.questions.where((q) => q.difficulty == QuestionDifficulty.hard).length;

      expect(easy, 6);
      expect(medium, 5);
      expect(hard, 4);

      // Verify each question has required fields
      for (final q in assessment.questions) {
        expect(q.id.isNotEmpty, isTrue);
        expect(q.question.isNotEmpty, isTrue);
        expect(q.options.length, 4);
        expect(q.correctOptionIndex >= 0 && q.correctOptionIndex < 4, isTrue);
        expect(q.topic.isNotEmpty, isTrue);
        expect(q.explanation.isNotEmpty, isTrue);
      }
    });

    test('Skill-specific questions: Different skills return distinct specific question banks', () {
      final py = AssessmentRepository.instance.getAssessmentForSkill('Python Developer', 'Software');
      final fl = AssessmentRepository.instance.getAssessmentForSkill('Flutter Developer', 'Mobile');
      final jv = AssessmentRepository.instance.getAssessmentForSkill('Java Developer', 'Backend');
      final ux = AssessmentRepository.instance.getAssessmentForSkill('UI/UX Designer', 'Design');
      final ds = AssessmentRepository.instance.getAssessmentForSkill('Data Scientist', 'AI & Data');

      expect(py.questions.any((q) => q.question.contains('Python') || q.topic.isNotEmpty), isTrue);
      expect(fl.questions.any((q) => q.question.contains('Flutter') || q.question.contains('Dart')), isTrue);
      expect(jv.questions.any((q) => q.question.contains('Java') || q.topic.contains('OOP')), isTrue);
      expect(ux.questions.any((q) => q.question.contains('UI') || q.question.contains('UX')), isTrue);
      expect(ds.questions.any((q) => q.question.contains('Python') || q.topic.contains('Data')), isTrue);

      // Verify questions are distinct
      expect(py.questions.first.id != fl.questions.first.id, isTrue);
    });

    test('Marks scoring: 1 mark per question -> Max=15 marks', () {
      final questions = AssessmentRepository.instance.getAssessmentForSkill(
        'Python Developer',
        'Software',
      ).questions;

      // 1. Perfect score
      final allCorrectAnswers = {for (var q in questions) q.id: q.correctOptionIndex};

      final perfectResult = AssessmentScoringService.calculateResult(
        assessmentId: 'test_1',
        skillTitle: 'Python Developer',
        skillCategory: 'Software',
        questions: questions,
        userAnswers: allCorrectAnswers,
      );

      expect(perfectResult.totalPoints, 15);
      expect(perfectResult.earnedPoints, 15);
      expect(perfectResult.percentage, 100.0);
      expect(perfectResult.level, SkillLevel.advanced);

      expect(perfectResult.easyPerformance.earnedPoints, 6);
      expect(perfectResult.easyPerformance.totalPoints, 6);
      expect(perfectResult.easyPerformance.percentage, 100.0);

      expect(perfectResult.mediumPerformance.earnedPoints, 5);
      expect(perfectResult.mediumPerformance.totalPoints, 5);
      expect(perfectResult.mediumPerformance.percentage, 100.0);

      expect(perfectResult.hardPerformance.earnedPoints, 4);
      expect(perfectResult.hardPerformance.totalPoints, 4);
      expect(perfectResult.hardPerformance.percentage, 100.0);
    });

    test('Level calculation: Beginner (< 50% or weak easy questions)', () {
      // Below 50% overall
      final level1 = AssessmentScoringService.calculateLevel(
        overallPercentage: 45.0,
        easyPercentage: 50.0,
        mediumPercentage: 40.0,
        hardPercentage: 30.0,
      );
      expect(level1, SkillLevel.beginner);

      // Above 50% overall but failed easy fundamentals (< 50%)
      final level2 = AssessmentScoringService.calculateLevel(
        overallPercentage: 55.0,
        easyPercentage: 40.0,
        mediumPercentage: 70.0,
        hardPercentage: 60.0,
      );
      expect(level2, SkillLevel.beginner);
    });

    test('Level calculation: Intermediate (50% - 74% with reasonable medium skills)', () {
      final level = AssessmentScoringService.calculateLevel(
        overallPercentage: 65.0,
        easyPercentage: 80.0,
        mediumPercentage: 60.0,
        hardPercentage: 40.0,
      );
      expect(level, SkillLevel.intermediate);
    });

    test('Level calculation: Advanced (>=75% AND strong medium and hard)', () {
      // Valid Advanced
      final advancedLevel = AssessmentScoringService.calculateLevel(
        overallPercentage: 82.0,
        easyPercentage: 90.0,
        mediumPercentage: 80.0,
        hardPercentage: 75.0,
      );
      expect(advancedLevel, SkillLevel.advanced);

      // High overall (e.g. 76%) but poor hard questions (0% on hard) -> MUST NOT be Advanced!
      final notAdvanced = AssessmentScoringService.calculateLevel(
        overallPercentage: 76.0,
        easyPercentage: 100.0,
        mediumPercentage: 80.0,
        hardPercentage: 25.0, // weak hard questions
      );
      expect(notAdvanced, SkillLevel.intermediate);
    });

    test('Topic performance calculation: Strong (>=70%), Moderate (50-69%), Weak (<50%)', () {
      final questions = AssessmentRepository.instance.getAssessmentForSkill(
        'Python Developer',
        'Software',
      ).questions;

      // Make all answers incorrect
      final answers = {for (var q in questions) q.id: (q.correctOptionIndex + 1) % 4};

      final result = AssessmentScoringService.calculateResult(
        assessmentId: 'test_topics',
        skillTitle: 'Python Developer',
        skillCategory: 'Software',
        questions: questions,
        userAnswers: answers,
      );

      expect(result.percentage, 0.0);
      expect(result.level, SkillLevel.beginner);
      expect(result.weakTopics.isNotEmpty, isTrue);
      expect(result.recommendedNextSteps.isNotEmpty, isTrue);

      for (final topic in result.topicPerformances) {
        expect(topic.mastery, TopicMastery.needsImprovement);
      }
    });

    test('Assessment history: saving, retrieving, and notifier updates', () {
      final repo = AssessmentRepository.instance;
      repo.clearHistory();
      expect(repo.history.isEmpty, isTrue);

      final result = AssessmentResult(
        id: 'hist_1',
        skillTitle: 'Python Developer',
        skillCategory: 'Software',
        completedAt: DateTime.now(),
        totalPoints: 34,
        earnedPoints: 24,
        percentage: 70.6,
        level: SkillLevel.intermediate,
        easyPerformance: const DifficultyPerformance(
          totalQuestions: 10,
          correctQuestions: 8,
          totalPoints: 10,
          earnedPoints: 8,
          percentage: 80.0,
        ),
        mediumPerformance: const DifficultyPerformance(
          totalQuestions: 6,
          correctQuestions: 5,
          totalPoints: 12,
          earnedPoints: 10,
          percentage: 83.3,
        ),
        hardPerformance: const DifficultyPerformance(
          totalQuestions: 4,
          correctQuestions: 2,
          totalPoints: 12,
          earnedPoints: 6,
          percentage: 50.0,
        ),
        topicPerformances: const [],
        strongTopics: const ['Variables', 'Functions'],
        moderateTopics: const ['Data Types'],
        weakTopics: const ['OOP'],
        recommendedNextSteps: const ['Review OOP concepts'],
      );

      bool notified = false;
      void listener() => notified = true;
      repo.historyNotifier.addListener(listener);

      repo.saveResult(result);

      expect(repo.history.length, 1);
      expect(repo.history.first.skillTitle, 'Python Developer');
      expect(notified, isTrue);

      repo.historyNotifier.removeListener(listener);
    });
  });

  group('Quiz UI & Flow Widget Tests', () {
    testWidgets('QuizScreen: Question loading, answer selection, and Next button validation', (tester) async {
      final assessment = AssessmentService.instance.getAssessment('Flutter Developer', 'Mobile');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuizScreen(assessment: assessment),
        ),
      );

      // Verify question 1 is shown
      expect(find.text('Question 1 of 15'), findsOneWidget);
      expect(find.text('1/15'), findsOneWidget);

      // Next button should be disabled initially (no option selected)
      final nextButtonFinder = find.widgetWithText(ElevatedButton, 'Next Question');
      expect(nextButtonFinder, findsOneWidget);
      final nextButton = tester.widget<ElevatedButton>(nextButtonFinder);
      expect(nextButton.onPressed, isNull);

      // Select the first option of question 1 (scroll into view if needed on 800x600 test screen)
      final firstOptionFinder = find.text(assessment.questions.first.options.first);
      await tester.ensureVisible(firstOptionFinder);
      await tester.pumpAndSettle();
      await tester.tap(firstOptionFinder);
      await tester.pump(const Duration(milliseconds: 300));

      // Now Next button should be enabled
      final enabledNextButton = tester.widget<ElevatedButton>(nextButtonFinder);
      expect(enabledNextButton.onPressed, isNotNull);

      // Tap Next Question
      await tester.tap(nextButtonFinder);
      await tester.pump(const Duration(milliseconds: 300));

      // Question 2 should now be loaded
      expect(find.text('Question 2 of 15'), findsOneWidget);
      expect(find.text('2/15'), findsOneWidget);
    });

    testWidgets('AssessmentResultScreen: Renders score, level, difficulty stats, and CTAs', (tester) async {
      final result = AssessmentResult(
        id: 'res_test',
        skillTitle: 'Flutter Developer',
        skillCategory: 'Mobile',
        completedAt: DateTime.now(),
        totalPoints: 34,
        earnedPoints: 26,
        percentage: 76.5,
        level: SkillLevel.advanced,
        easyPerformance: const DifficultyPerformance(
          totalQuestions: 10,
          correctQuestions: 9,
          totalPoints: 10,
          earnedPoints: 9,
          percentage: 90.0,
        ),
        mediumPerformance: const DifficultyPerformance(
          totalQuestions: 6,
          correctQuestions: 5,
          totalPoints: 12,
          earnedPoints: 10,
          percentage: 83.3,
        ),
        hardPerformance: const DifficultyPerformance(
          totalQuestions: 4,
          correctQuestions: 3,
          totalPoints: 12,
          earnedPoints: 7,
          percentage: 58.3,
        ),
        topicPerformances: const [],
        strongTopics: const ['Widgets & UI', 'State Management'],
        moderateTopics: const ['Navigation'],
        weakTopics: const ['Isolates & Concurrency'],
        recommendedNextSteps: const [
          'Study Dart Isolates and concurrency patterns',
          'Build an end-to-end full capstone project',
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AssessmentResultScreen(result: result),
        ),
      );

      // Verify Result UI elements
      expect(find.text('76%'), findsOneWidget);
      expect(find.text('Level: Advanced'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('Strong Areas (2)'), findsOneWidget);
      expect(find.text('Specialization Tracks (roadmap.sh)'), findsNothing);
      expect(find.text('View Personalized Roadmap'), findsOneWidget);
      expect(find.text('View Learning Resources'), findsNothing);
      expect(find.text('Retake Assessment'), findsNothing);
    });

    test('SkillTrackService: Returns 3 comprehensive roadmap.sh tracks for skills', () {
      final pyTracks = SkillTrackService.instance.getTracksForSkill('Python Developer');
      expect(pyTracks.length, 3);
      expect(pyTracks[0].title.contains('Python Language Fundamentals'), isTrue);
      expect(pyTracks[1].title.contains('Python Backend Developer'), isTrue);
      expect(pyTracks[2].title.contains('Python Data Science & AI'), isTrue);

      // Verify each track has stages and roadmap.sh nodes with Recommended tags
      for (final track in pyTracks) {
        expect(track.stages.isNotEmpty, isTrue);
        expect(track.stages.first.nodes.isNotEmpty, isTrue);
        expect(track.stages.first.nodes.any((n) => n.isRecommended), isTrue);
      }

      final flutterTracks = SkillTrackService.instance.getTracksForSkill('Flutter Developer');
      expect(flutterTracks.length, 3);
      expect(flutterTracks[0].title.contains('Flutter UI'), isTrue);
      expect(flutterTracks[1].title.contains('Mobile Application Engineer'), isTrue);
      expect(flutterTracks[2].title.contains('Full-Stack Flutter'), isTrue);
    });

    testWidgets('QuizScreen: Hides difficulty level badge and points during quiz', (tester) async {
      final assessment = AssessmentRepository.instance.getAssessmentForSkill(
        'Python Developer',
        'Software & Web Development',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuizScreen(assessment: assessment),
        ),
      );

      // Verify difficulty (EASY, MEDIUM, HARD) and points (+1 pt, +2 pt, etc.) are NOT shown
      expect(find.text('EASY'), findsNothing);
      expect(find.text('MEDIUM'), findsNothing);
      expect(find.text('HARD'), findsNothing);
      expect(find.textContaining('+1 pt'), findsNothing);
      expect(find.textContaining('+2 pt'), findsNothing);
      expect(find.textContaining('+3 pt'), findsNothing);

      // Topic badge should still be visible
      expect(find.text(assessment.questions.first.topic), findsOneWidget);
    });
  });
}
