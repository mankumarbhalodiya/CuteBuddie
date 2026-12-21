import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/course_tracking_service.dart';
import 'services/daily_practice_service.dart';
import 'services/quiz_report_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.instance.loadLocalCache();
  await DailyPracticeService.instance.initFromLocal();
  await QuizReportService.instance.initFromLocal();
  _syncAllFromBackend();
  runApp(const CutebuddieApp());
}

Future<void> _syncAllFromBackend() async {
  await Future.wait([
    SettingsService.instance.syncFromBackend(),
    CourseTrackingService.instance.syncFromBackend(),
  ]);
  await DailyPracticeService.instance.syncForEnrolledCourses(
    CourseTrackingService.instance.enrolledCourses,
  );
}

class CutebuddieApp extends StatefulWidget {
  const CutebuddieApp({super.key});

  @override
  State<CutebuddieApp> createState() => _CutebuddieAppState();
}

class _CutebuddieAppState extends State<CutebuddieApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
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
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: const TextScaler.linear(1.0),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
