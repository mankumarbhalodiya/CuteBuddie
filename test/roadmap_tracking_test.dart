import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roadmap/models/skill_data.dart';
import 'package:roadmap/models/subject_roadmap_data.dart';
import 'package:roadmap/screens/roadmap/roadmap_screen.dart';
import 'package:roadmap/services/course_tracking_service.dart';
import 'package:roadmap/theme/app_theme.dart';

void main() {
  setUp(() {
    CourseTrackingService.instance.seedSampleCoursesForTesting();
  });

  group('CourseTrackingService Unit Tests', () {
    test('Initializes with default enrolled courses', () {
      final enrolled = CourseTrackingService.instance.enrolledCourses;
      expect(enrolled.isNotEmpty, isTrue);
      expect(CourseTrackingService.instance.isEnrolled('Python Developer'), isTrue);
      expect(CourseTrackingService.instance.isEnrolled('Flutter Developer'), isTrue);
    });

    test('One-line text and two-line formatted getters work properly', () {
      final course = CourseTrackingService.instance.getEnrolledCourse('Python Developer')!;
      // Line 1: Full progress
      expect(course.line1FullProgress, contains('Full Progress:'));
      expect(course.line1FullProgress, contains('milestones completed'));

      // Line 2: Quiz marks
      expect(course.line2QuizMarks, contains('Quiz Marks:'));
      expect(course.line2QuizMarks, contains('17/20'));
      expect(course.line2QuizMarks, contains('85%'));
    });

    test('Toggling milestone updates progress percentage and notifies listeners', () {
      final initialCourse = CourseTrackingService.instance.getEnrolledCourse('Python Developer')!;
      final initialPct = initialCourse.progressPercentage;

      // Toggle phase index 0 off
      CourseTrackingService.instance.togglePhaseCompletion('Python Developer', 0);
      final updatedCourse = CourseTrackingService.instance.getEnrolledCourse('Python Developer')!;
      expect(updatedCourse.progressPercentage, isNot(equals(initialPct)));

      // Toggle phase index 0 back on
      CourseTrackingService.instance.togglePhaseCompletion('Python Developer', 0);
    });

    test('Enrolling new language and updating quiz score', () {
      CourseTrackingService.instance.enroll('JavaScript Developer');
      expect(CourseTrackingService.instance.isEnrolled('JavaScript Developer'), isTrue);

      CourseTrackingService.instance.updateQuizResult(
        skillTitle: 'JavaScript Developer',
        earnedPoints: 19,
        totalPoints: 20,
        percentage: 95,
        level: 'Advanced',
      );

      final jsCourse = CourseTrackingService.instance.getEnrolledCourse('JavaScript Developer')!;
      expect(jsCourse.quizEarnedPoints, 19);
      expect(jsCourse.quizScore, 95);
      expect(jsCourse.line2QuizMarks, contains('19/20'));
      expect(jsCourse.line2QuizMarks, contains('95%'));
    });

    test('Reset course progress clears milestones and quiz marks', () {
      CourseTrackingService.instance.resetCourseProgress('Python Developer');
      final resetCourse = CourseTrackingService.instance.getEnrolledCourse('Python Developer')!;
      expect(resetCourse.completedPhaseIndices.isEmpty, isTrue);
      expect(resetCourse.quizScore, isNull);
      expect(resetCourse.quizEarnedPoints, isNull);
      expect(resetCourse.progressPercentage, 0);
    });

    test('Clear all courses clears state to empty', () {
      CourseTrackingService.instance.clearAllCourses();
      expect(CourseTrackingService.instance.enrolledCourses.isEmpty, isTrue);
      expect(CourseTrackingService.instance.activeCourse, isNull);
    });
  });

  group('RoadmapScreen UI Widget Tests', () {
    testWidgets('Displays one-line row for enrolled course, expands to show two lines on click', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoadmapScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Top Header and Summary Stats
      expect(find.text('Roadmap & Course Tracker'), findsOneWidget);
      expect(find.text('Enrolled'), findsOneWidget);
      expect(find.text('Milestones'), findsOneWidget);
      expect(find.text('Avg Quiz'), findsOneWidget);

      // Verify language name and Details button are visible on one line
      expect(find.text('Dart & Flutter'), findsOneWidget);
      expect(find.text('Details'), findsWidgets);

      // Tap the enrolled course row to open SubjectRoadmapDetailScreen
      final flutterRow = find.text('Dart & Flutter').first;
      await tester.tap(flutterRow);
      await tester.pumpAndSettle();

      // Verify SubjectRoadmapDetailScreen opens with modules & step-by-step topics
      expect(find.text('Roadmap Milestones'), findsOneWidget);
      expect(find.textContaining('Overall Progress:'), findsOneWidget);
      expect(find.textContaining('Module 1:'), findsWidgets);
    });
  });

  group('All 8 Domains & 99 Subjects Roadmap Coverage', () {
    test('Every subject in all 8 domains has a non-null roadmap with modules and topics', () {
      expect(SkillRepository.categories.length, 8);
      final missing = <String>[];
      int totalSubjects = 0;
      for (final cat in SkillRepository.categories) {
        for (final skill in cat.skills) {
          totalSubjects++;
          final spec = SubjectRoadmapRepository.getForSubject(skill.title);
          if (spec == null || spec.phases.isEmpty) {
            missing.add('${cat.title} -> ${skill.title}');
          }
        }
      }
      expect(totalSubjects, 99);
      expect(missing, isEmpty, reason: 'Missing roadmaps: $missing');
    });
  });
}
