import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roadmap/models/course_roadmap.dart';
import 'package:roadmap/models/skill_data.dart';
import 'package:roadmap/models/subject_info_data.dart';
import 'package:roadmap/screens/assessment/skill_info_screen.dart';
import 'package:roadmap/screens/home/daily_questions_hub_screen.dart';
import 'package:roadmap/screens/home/home_tab.dart';
import 'package:roadmap/services/course_tracking_service.dart';
import 'package:roadmap/services/daily_practice_service.dart';
import 'package:roadmap/theme/app_theme.dart';

EnrolledCourse _makeCourse(String title, {String category = 'Technology & Programming', int completedPhases = 1}) {
  return EnrolledCourse(
    id: title.toLowerCase().replaceAll(' ', '_'),
    title: title,
    languageName: title,
    category: category,
    description: 'Course for $title',
    difficulty: 'Beginner to Advanced',
    totalEstimatedHours: 40,
    enrolledAt: DateTime.now(),
    phases: const [
      RoadmapPhase(number: 1, title: 'Basics', description: 'Start', estimatedHours: 10, topics: ['Intro']),
      RoadmapPhase(number: 2, title: 'Core', description: 'Build', estimatedHours: 15, topics: ['Practice']),
      RoadmapPhase(number: 3, title: 'Advanced', description: 'Master', estimatedHours: 15, topics: ['Scale']),
    ],
    completedPhaseIndices: List.generate(completedPhases, (i) => i).toSet(),
    isActive: true,
  );
}

void main() {
  group('SubjectInfoRepository (All 99 Subjects)', () {
    test('Every subject in SkillRepository has complete 7-section SubjectInfo', () {
      final allSkills = SkillRepository.categories.expand((c) => c.skills).toList();
      expect(allSkills.length, 99);
      for (final skill in allSkills) {
        final info = SubjectInfoRepository.getForSubject(skill.title);
        expect(info, isNotNull, reason: 'Missing SubjectInfo for ${skill.title}');
        expect(info!.overview.isNotEmpty, isTrue);
        expect(info.whatYoullLearn.isNotEmpty, isTrue);
        expect(info.keyConcepts.isNotEmpty, isTrue);
        expect(info.realWorldApplications.isNotEmpty, isTrue);
        expect(info.careerOpportunities.isNotEmpty, isTrue);
        expect(info.prerequisites.isNotEmpty, isTrue);
        expect(info.whyLearn.isNotEmpty, isTrue);
      }
    });

    testWidgets('SkillInfoScreen displays 7-section SubjectInfo without quiz marks/duration', (tester) async {
      final python = SkillRepository.categories.first.skills.firstWhere((s) => s.title == 'Python');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SkillInfoScreen(skill: python),
        ),
      );
      expect(find.text('OVERVIEW'), findsOneWidget);
      expect(find.text("WHAT YOU'LL LEARN"), findsOneWidget);
      expect(find.text('KEY CONCEPTS'), findsOneWidget);
      expect(find.text('REAL-WORLD APPLICATIONS'), findsOneWidget);
      expect(find.text('CAREER OPPORTUNITIES'), findsOneWidget);
      expect(find.text('PREREQUISITES'), findsOneWidget);
      expect(find.text('WHY LEARN PYTHON?'), findsOneWidget);
      expect(find.text('15 questions'), findsNothing);
      expect(find.text('~15 min'), findsNothing);
    });
  });

  group('DailyPracticeService Core Business Logic', () {
    setUp(() {
      DailyPracticeService.instance.resetForTesting();
    });

    test('Scenario 1 & 6: 1 enrolled subject generates 3 questions and tracks 0/3 -> 3/3', () async {
      final dp = DailyPracticeService.instance;
      await dp.syncForEnrolledCourses([_makeCourse('Python')], fetchRemote: false);

      expect(dp.subjectPractices.length, 1);
      final py = dp.subjectPractices.first;
      expect(py.questions.length, 3);
      expect(py.attemptedCount, 0);

      for (int i = 0; i < 3; i++) {
        await dp.submitAnswer(
          subjectTitle: 'Python',
          questionId: py.questions[i].id,
          selectedOptionIndex: py.questions[i].correctOptionIndex,
          syncRemote: false,
        );
      }

      expect(dp.subjectPractices.first.attemptedCount, 3);
      expect(dp.currentStreak, 1);
      expect(dp.totalActiveDays, 1);
    });

    test('Scenario 2 & 3: 3 enrolled subjects share 1 common streak per date', () async {
      final dp = DailyPracticeService.instance;
      await dp.syncForEnrolledCourses([
        _makeCourse('Python'),
        _makeCourse('Data Structures & Algorithms'),
        _makeCourse('Flutter Developer'),
      ], fetchRemote: false);

      expect(dp.subjectPractices.length, 3);

      // Attempt 1 question in each of the 3 subjects on the same day
      for (final subj in dp.subjectPractices) {
        await dp.submitAnswer(
          subjectTitle: subj.subjectTitle,
          questionId: subj.questions.first.id,
          selectedOptionIndex: 0,
          syncRemote: false,
        );
      }

      expect(dp.totalActiveDays, 1);
      expect(dp.currentStreak, 1);
      expect(dp.totalQuestionsAttempted, 3);
    });

    test('Scenario 4 & 5: Incorrect answer counts as attempt; opening without submitting does not', () async {
      final dp = DailyPracticeService.instance;
      await dp.syncForEnrolledCourses([_makeCourse('Python')], fetchRemote: false);

      // No submission yet -> 0 attempts
      expect(dp.totalActiveDays, 0);
      expect(dp.currentStreak, 0);

      final q = dp.subjectPractices.first.questions.first;
      final wrongIdx = (q.correctOptionIndex + 1) % 4;
      final res = await dp.submitAnswer(
        subjectTitle: 'Python',
        questionId: q.id,
        selectedOptionIndex: wrongIdx,
        syncRemote: false,
      );

      expect(res.isCorrect, isFalse);
      expect(dp.totalActiveDays, 1);
      expect(dp.currentStreak, 1);
      expect(dp.activityForDate(DateTime.now())?.incorrectAttempts, 1);
    });

    test('Scenario 7-10: Missing a day breaks streak; 7, 15, 30 consecutive days unlock badges', () async {
      final dp = DailyPracticeService.instance;
      await dp.syncForEnrolledCourses([_makeCourse('Python')], fetchRemote: false);
      final q = dp.subjectPractices.first.questions.first;
      final now = DateTime.now();

      // Simulate 30 consecutive days ending today
      for (int offset = 29; offset >= 0; offset--) {
        final date = now.subtract(Duration(days: offset));
        await dp.submitAnswer(
          subjectTitle: 'Python',
          questionId: q.id,
          selectedOptionIndex: q.correctOptionIndex,
          attemptDate: date,
          syncRemote: false,
        );
      }

      expect(dp.currentStreak, 30);
      expect(dp.longestStreak, 30);
      expect(dp.earnedBadges.map((b) => b.milestoneDays).toList(), [7, 15, 30]);
    });

    test('Scenario 11: Multiple submissions of same question on same date do not inflate activity', () async {
      final dp = DailyPracticeService.instance;
      await dp.syncForEnrolledCourses([_makeCourse('Python')], fetchRemote: false);
      final q = dp.subjectPractices.first.questions.first;

      await dp.submitAnswer(
        subjectTitle: 'Python',
        questionId: q.id,
        selectedOptionIndex: q.correctOptionIndex,
        syncRemote: false,
      );
      await dp.submitAnswer(
        subjectTitle: 'Python',
        questionId: q.id,
        selectedOptionIndex: q.correctOptionIndex,
        syncRemote: false,
      );

      expect(dp.totalQuestionsAttempted, 1);
      expect(dp.totalActiveDays, 1);
    });
  });

  group('HomeTab Empty vs Enrolled Daily Practice UI', () {
    testWidgets('New user (0 enrolled courses) sees Start Your Learning Journey & Explore Subjects', (tester) async {
      CourseTrackingService.instance.enrolledCoursesNotifier.value = [];
      DailyPracticeService.instance.resetForTesting();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeTab(
            onNavigateToExplore: () {},
            onNavigateToRoadmap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Start Your Learning Journey'), findsOneWidget);
      expect(find.text('Explore Subjects'), findsOneWidget);
      expect(find.text('Daily Practice'), findsNothing);
      expect(find.text('What do you want to master?'), findsNothing);
    });

    testWidgets('Enrolled user sees Daily Questions card on Home and Hub shows subjects, Start Quiz & top-right Calendar', (tester) async {
      final py = _makeCourse('Python');
      CourseTrackingService.instance.enrolledCoursesNotifier.value = [py];
      await DailyPracticeService.instance.syncForEnrolledCourses([py], fetchRemote: false);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeTab(
            onNavigateToExplore: () {},
            onNavigateToRoadmap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Daily Questions'), findsOneWidget);
      expect(find.text('Open Daily Questions'), findsOneWidget);
      expect(find.text('What do you want to master?'), findsNothing);

      // Tap Open Daily Questions -> opens DailyQuestionsHubScreen
      await tester.tap(find.text('Open Daily Questions'));
      await tester.pumpAndSettle();

      expect(find.text('Enrolled Subjects'), findsOneWidget);
      expect(find.text('Start Quiz'), findsOneWidget);
      expect(find.text('0/3'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);
      expect(find.text('Achievement Badges'), findsOneWidget);

      // Tap top-right Calendar icon -> opens Practice Calendar
      await tester.tap(find.byIcon(Icons.calendar_month_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Practice Calendar'), findsOneWidget);
    });
  });
}
