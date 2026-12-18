import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roadmap/models/assessment_result.dart';
import 'package:roadmap/models/learning_preferences.dart';
import 'package:roadmap/models/user_profile.dart';
import 'package:roadmap/repositories/assessment_repository.dart';
import 'package:roadmap/screens/settings/appearance_screen.dart';
import 'package:roadmap/screens/settings/assessment_history_screen.dart';
import 'package:roadmap/screens/settings/help_screen.dart';
import 'package:roadmap/screens/settings/learning_preferences_screen.dart';
import 'package:roadmap/screens/settings/my_roadmaps_screen.dart';
import 'package:roadmap/screens/settings/my_skills_screen.dart';
import 'package:roadmap/screens/settings/notification_settings_screen.dart';
import 'package:roadmap/screens/settings/settings_screen.dart';
import 'package:roadmap/services/assessment_service.dart';
import 'package:roadmap/services/course_tracking_service.dart';
import 'package:roadmap/services/settings_service.dart';
import 'package:roadmap/theme/app_theme.dart';

void main() {
  group('Settings Unit & Service Tests', () {
    test('SettingsService: ThemeMode updates notify listeners', () {
      final service = SettingsService.instance;
      service.setThemeMode(ThemeMode.light);
      expect(service.themeMode, ThemeMode.light);

      bool notified = false;
      void listener() => notified = true;
      service.themeModeNotifier.addListener(listener);

      service.setThemeMode(ThemeMode.dark);
      expect(service.themeMode, ThemeMode.dark);
      expect(notified, isTrue);

      service.themeModeNotifier.removeListener(listener);
    });

    test('SettingsService: Notification toggles update and notify', () {
      final service = SettingsService.instance;
      final original = service.notificationSettings;

      service.updateNotificationSettings(
        original.copyWith(learningReminders: false, assessmentReminders: false),
      );

      expect(service.notificationSettings.learningReminders, isFalse);
      expect(service.notificationSettings.assessmentReminders, isFalse);
    });

    test('SettingsService: Learning preferences update daily study time & goal', () {
      final service = SettingsService.instance;
      service.updateLearningPreferences(
        const LearningPreferences(
          dailyLearningTime: '2 hours',
          preferredStyle: 'Hands-on Projects',
          primaryGoal: 'Prepare for interviews',
          experienceLevel: 'Some experience',
        ),
      );

      expect(service.learningPreferences.dailyLearningTime, '2 hours');
      expect(service.learningPreferences.primaryGoal, 'Prepare for interviews');
      expect(service.learningPreferences.experienceLevel, 'Some experience');
    });

    test('SettingsService: User profile update', () {
      final service = SettingsService.instance;
      service.updateUserProfile(
        const UserProfile(
          username: 'Jane Developer',
          email: 'jane@cutebuddie.dev',
          bio: 'Building awesome apps',
          activeRoadmap: 'Python Developer',
        ),
      );

      expect(service.userProfile.username, 'Jane Developer');
      expect(service.userProfile.activeRoadmap, 'Python Developer');
    });

    test('SettingsService: Clear all local data resets profile, history, and courses', () {
      CourseTrackingService.instance.enroll('Python Developer');
      AssessmentRepository.instance.saveResult(
        AssessmentResult(
          id: 'test_asmt',
          skillTitle: 'Python Developer',
          skillCategory: 'Software',
          completedAt: DateTime.now(),
          totalPoints: 34,
          earnedPoints: 27,
          percentage: 79.4,
          level: SkillLevel.advanced,
          easyPerformance: const DifficultyPerformance(
            totalQuestions: 10,
            correctQuestions: 10,
            totalPoints: 10,
            earnedPoints: 10,
            percentage: 100.0,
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
          strongTopics: const ['OOP'],
          moderateTopics: const ['Syntax'],
          weakTopics: const ['APIs'],
          recommendedNextSteps: const ['Practice APIs'],
        ),
      );

      expect(CourseTrackingService.instance.enrolledCourses.isNotEmpty, isTrue);
      expect(AssessmentService.instance.history.isNotEmpty, isTrue);

      SettingsService.instance.clearAllLocalData();

      expect(CourseTrackingService.instance.enrolledCourses.isEmpty, isTrue);
      expect(AssessmentService.instance.history.isEmpty, isTrue);
    });
  });

  group('Settings UI & Navigation Widget Tests', () {
    testWidgets('SettingsScreen: Displays all grouped sections and tiles', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Section Headers
      expect(find.text('PROFILE'), findsOneWidget);
      expect(find.text('LEARNING'), findsOneWidget);
      expect(find.text('APP'), findsOneWidget);
      expect(find.text('PRIVACY & SECURITY'), findsOneWidget);
      expect(find.text('SUPPORT'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);

      // Verify Key Tiles
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('My Skills'), findsOneWidget);
      expect(find.text('Assessment History'), findsOneWidget);
      expect(find.text('My Roadmaps'), findsOneWidget);
      expect(find.text('Learning Preferences'), findsOneWidget);
      expect(find.text('Daily Learning Time'), findsOneWidget);
      expect(find.text('Learning Goal'), findsOneWidget);
      expect(find.text('Experience Level'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Security'), findsOneWidget);
      expect(find.text('Clear Local Data'), findsOneWidget);
      expect(find.text('Help & FAQ'), findsOneWidget);
      expect(find.text('About Cutebuddie'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);
    });

    testWidgets('SettingsScreen: Logout tap displays confirmation dialog with Cancel and Log Out', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.scrollUntilVisible(find.text('Log Out'), 100);
      await tester.tap(find.text('Log Out'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify dialog appears
      expect(find.text('Are you sure you want to log out?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Log Out'), findsWidgets);

      // Tap Cancel to dismiss dialog
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Are you sure you want to log out?'), findsNothing);
    });

    testWidgets('AppearanceScreen: Can select System, Light, and Dark mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AppearanceScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('System Default'), findsOneWidget);
      expect(find.text('Light Theme'), findsOneWidget);
      expect(find.text('Dark Theme'), findsOneWidget);

      // Tap Light Theme
      await tester.tap(find.text('Light Theme'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(SettingsService.instance.themeMode, ThemeMode.light);

      // Tap Dark Theme
      await tester.tap(find.text('Dark Theme'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(SettingsService.instance.themeMode, ThemeMode.dark);
    });

    testWidgets('NotificationSettingsScreen: Toggles update switches', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const NotificationSettingsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Learning Reminders'), findsOneWidget);
      expect(find.text('Daily Study Reminder'), findsOneWidget);
      expect(find.text('Roadmap Progress Updates'), findsOneWidget);
      expect(find.text('Assessment Reminders'), findsOneWidget);

      final switches = find.byType(Switch);
      expect(switches, findsNWidgets(4));

      await tester.tap(switches.first);
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('AssessmentHistoryScreen: Shows empty state when no history, and card when history exists', (tester) async {
      AssessmentService.instance.clearHistory();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AssessmentHistoryScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Empty state
      expect(find.text('No Assessments Yet'), findsOneWidget);
      expect(find.text('Explore Skills'), findsOneWidget);

      // Now add a test history record
      AssessmentRepository.instance.saveResult(
        AssessmentResult(
          id: 'h_test',
          skillTitle: 'Python Developer',
          skillCategory: 'Software',
          completedAt: DateTime.now(),
          totalPoints: 34,
          earnedPoints: 25,
          percentage: 73.5,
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
            earnedPoints: 7,
            percentage: 58.3,
          ),
          topicPerformances: const [],
          strongTopics: const ['Syntax', 'Functions'],
          moderateTopics: const ['OOP'],
          weakTopics: const ['APIs'],
          recommendedNextSteps: const ['Practice APIs'],
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));

      // Card appears
      expect(find.text('Python Developer'), findsOneWidget);
      expect(find.text('73%'), findsOneWidget);
      expect(find.text('Intermediate'), findsOneWidget);
    });

    testWidgets('MySkillsScreen: Shows empty state when 0 skills, card when enrolled', (tester) async {
      CourseTrackingService.instance.clearAllCourses();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MySkillsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text("You haven't started learning any skills yet."), findsOneWidget);
      expect(find.text('Explore Skills'), findsOneWidget);

      // Now enroll a skill
      CourseTrackingService.instance.enroll('Flutter Developer');
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(find.text('View Roadmap'), findsOneWidget);
    });

    testWidgets('MyRoadmapsScreen: Shows empty state when 0 roadmaps, card when enrolled', (tester) async {
      CourseTrackingService.instance.clearAllCourses();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MyRoadmapsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('No roadmaps yet'), findsOneWidget);
      expect(find.text('Explore Skills'), findsOneWidget);

      // Enroll Python Developer
      CourseTrackingService.instance.enroll('Python Developer');
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Python Developer'), findsOneWidget);
      expect(find.text('Open Roadmap'), findsOneWidget);
    });

    testWidgets('HelpFaqScreen: Expands FAQ card on tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HelpFaqScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('What is Cutebuddie?'), findsOneWidget);
      expect(find.text('How is my skill level calculated?'), findsOneWidget);

      // Tap the first FAQ
      await tester.tap(find.text('What is Cutebuddie?'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('intelligent skill-building and career navigation app'), findsOneWidget);
    });

    testWidgets('LearningPreferencesScreen: Can select options and save', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LearningPreferencesScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Daily Learning Commitment'), findsOneWidget);
      expect(find.text('1 hour'), findsOneWidget);
      expect(find.text('2 hours'), findsOneWidget);

      // Select '2 hours'
      await tester.tap(find.text('2 hours'));
      await tester.pump(const Duration(milliseconds: 300));

      // Scroll and Tap Save
      await tester.scrollUntilVisible(find.text('Save Preferences'), 100);
      await tester.tap(find.text('Save Preferences'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(SettingsService.instance.learningPreferences.dailyLearningTime, '2 hours');
    });
  });
}
