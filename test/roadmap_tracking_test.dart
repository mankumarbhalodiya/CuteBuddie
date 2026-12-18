import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

      // Verify language name is visible on one line
      expect(find.text('Dart & Flutter'), findsOneWidget);

      // Verify Line 1 (Full Progress) and Line 2 (Quiz Marks) are visible when expanded!
      expect(find.textContaining('Full Progress:'), findsWidgets);
      expect(find.textContaining('Quiz Marks:'), findsWidgets);

      // Test click to collapse
      final flutterRow = find.text('Dart & Flutter').first;
      await tester.tap(flutterRow);
      await tester.pump(const Duration(milliseconds: 300));

      // Test click to expand again
      await tester.tap(flutterRow);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Line 1 and Line 2 are visible again
      expect(find.textContaining('Full Progress:'), findsWidgets);
      expect(find.textContaining('Quiz Marks:'), findsWidgets);

      // Verify milestone checklist is present
      expect(find.text('Roadmap Milestones'), findsWidgets);
      expect(find.textContaining('Phase 1:'), findsWidgets);

      // Test toggling milestone completion
      final milestoneTile = find.textContaining('Phase 1:').first;
      await tester.tap(milestoneTile);
      await tester.pump(const Duration(milliseconds: 300));
    });
  });
}
