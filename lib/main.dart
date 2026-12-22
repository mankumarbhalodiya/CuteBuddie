import 'package:flutter/material.dart';
import 'repositories/assessment_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_service.dart';
import 'services/course_tracking_service.dart';
import 'services/daily_practice_service.dart';
import 'services/local_session_service.dart';
import 'services/notification_service.dart';
import 'services/quiz_report_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.instance.loadLocalCache();
  await Future.wait([
    CourseTrackingService.instance.initFromLocal(),
    AssessmentRepository.instance.initFromLocal(),
    DailyPracticeService.instance.initFromLocal(),
    QuizReportService.instance.initFromLocal(),
  ]);
  _syncAllFromBackend();
  runApp(const CutebuddieApp());
}

Future<void> _syncAllFromBackend() async {
  final session = LocalSessionService.instance;
  if (!session.isLoggedIn || (session.authToken?.isEmpty ?? true)) {
    return;
  }
  await Future.wait([
    SettingsService.instance.syncFromBackend(),
    CourseTrackingService.instance.syncFromBackend(),
    AssessmentRepository.instance.syncFromBackend(),
    QuizReportService.instance.syncFromBackend(),
  ]);
  await DailyPracticeService.instance.syncForEnrolledCourses(
    CourseTrackingService.instance.enrolledCourses,
  );
  SettingsService.instance.recalculateLearningLevel();
}

class CutebuddieApp extends StatefulWidget {
  const CutebuddieApp({super.key});

  @override
  State<CutebuddieApp> createState() => _CutebuddieAppState();
}

class _CutebuddieAppState extends State<CutebuddieApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.init();
    ApiService.instance.onSessionExpired = () {
      SettingsService.instance.deleteLocalAccountData();
      _navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      NotificationService.instance.scaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Session expired. Please sign in again.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    };
  }

  @override
  void dispose() {
    ApiService.instance.onSessionExpired = null;
    NotificationService.instance.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncAllFromBackend();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: SettingsService.instance.themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'CuteBuddie',
          navigatorKey: _navigatorKey,
          scaffoldMessengerKey: NotificationService.instance.scaffoldMessengerKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return ValueListenableBuilder<double>(
              valueListenable: SettingsService.instance.fontScaleNotifier,
              builder: (context, fontScale, _) {
                return MediaQuery(
                  data: mediaQuery.copyWith(
                    textScaler: TextScaler.linear(fontScale),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
