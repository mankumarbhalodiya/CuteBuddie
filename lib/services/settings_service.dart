import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/learning_preferences.dart';
import '../models/notification_settings.dart';
import '../models/user_profile.dart';
import '../repositories/settings_repository.dart';
import 'api_service.dart';
import 'assessment_service.dart';
import 'course_tracking_service.dart';
import 'daily_practice_service.dart';
import 'local_session_service.dart';
import 'notification_service.dart';

class SettingsService {
  SettingsService._internal() {
    _profileNotifier = ValueNotifier<UserProfile>(_repository.userProfile);
    _preferencesNotifier = ValueNotifier<LearningPreferences>(_repository.learningPreferences);
    _notificationsNotifier = ValueNotifier<NotificationSettings>(_repository.notificationSettings);
    _themeModeNotifier = ValueNotifier<ThemeMode>(_repository.themeMode);
    _languageNotifier = ValueNotifier<String>(_repository.language);
    _fontScaleNotifier = ValueNotifier<double>(1.0);
  }

  static final SettingsService instance = SettingsService._internal();
  static const String _fontScaleKey = 'cutebuddie_font_scale';
  final SettingsRepository _repository = SettingsRepository.instance;

  late final ValueNotifier<UserProfile> _profileNotifier;
  late final ValueNotifier<LearningPreferences> _preferencesNotifier;
  late final ValueNotifier<NotificationSettings> _notificationsNotifier;
  late final ValueNotifier<ThemeMode> _themeModeNotifier;
  late final ValueNotifier<String> _languageNotifier;
  late final ValueNotifier<double> _fontScaleNotifier;

  ValueNotifier<UserProfile> get profileNotifier => _profileNotifier;
  ValueNotifier<LearningPreferences> get preferencesNotifier => _preferencesNotifier;
  ValueNotifier<NotificationSettings> get notificationsNotifier => _notificationsNotifier;
  ValueNotifier<ThemeMode> get themeModeNotifier => _themeModeNotifier;
  ValueNotifier<String> get languageNotifier => _languageNotifier;
  ValueNotifier<double> get fontScaleNotifier => _fontScaleNotifier;

  UserProfile get userProfile => _profileNotifier.value;
  LearningPreferences get learningPreferences => _preferencesNotifier.value;
  NotificationSettings get notificationSettings => _notificationsNotifier.value;
  ThemeMode get themeMode => _themeModeNotifier.value;
  String get language => _languageNotifier.value;
  double get fontScale => _fontScaleNotifier.value;

  /// Restores last saved userId, themeMode, and language from phone storage
  Future<void> loadLocalCache() async {
    final session = LocalSessionService.instance;
    await session.init();

    ApiService.instance.setCurrentUserId(session.userId);
    ApiService.instance.setAuthToken(session.authToken);
    if (session.apiBaseUrl != null && session.apiBaseUrl!.isNotEmpty) {
      ApiService.instance.setBaseUrl(session.apiBaseUrl!);
    }

    _repository.updateThemeMode(session.themeMode);
    _themeModeNotifier.value = session.themeMode;

    _repository.updateLanguage(session.language);
    _languageNotifier.value = session.language;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedScale = prefs.getDouble(_fontScaleKey);
      if (savedScale != null && savedScale >= 0.85 && savedScale <= 1.25) {
        _fontScaleNotifier.value = savedScale;
      }
    } catch (_) {}

    if (session.isLoggedIn && session.email != null) {
      final updated = _repository.userProfile.copyWith(
        username: session.username ?? _repository.userProfile.username,
        email: session.email,
      );
      _repository.updateUserProfile(updated);
      _profileNotifier.value = updated;
    }
  }

  /// Loads profile and settings from backend MySQL if available
  Future<void> syncFromBackend([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    final profile = await ApiService.instance.fetchUserProfile(uid);
    if (profile != null) {
      _repository.updateUserProfile(profile);
      _profileNotifier.value = profile;
    }
    final settings = await ApiService.instance.fetchUserSettings(uid);
    if (settings != null) {
      if (settings['themeMode'] != null) {
        final parsed = ThemeMode.values.firstWhere(
          (m) => m.name == settings['themeMode'],
          orElse: () => ThemeMode.light,
        );
        final mode = parsed == ThemeMode.system ? ThemeMode.light : parsed;
        _repository.updateThemeMode(mode);
        _themeModeNotifier.value = mode;
        LocalSessionService.instance.saveThemeMode(mode);
      }
      if (settings['language'] != null) {
        final lang = settings['language'] as String;
        _repository.updateLanguage(lang);
        _languageNotifier.value = lang;
        LocalSessionService.instance.saveLanguage(lang);
      }
      if (settings['learningPreferences'] != null) {
        final prefs = LearningPreferences.fromMap(
          settings['learningPreferences'] as Map<String, dynamic>,
        );
        _repository.updateLearningPreferences(prefs);
        _preferencesNotifier.value = prefs;
      }
      if (settings['notificationSettings'] != null) {
        final notifs = NotificationSettings.fromMap(
          settings['notificationSettings'] as Map<String, dynamic>,
        );
        _repository.updateNotificationSettings(notifs);
        _notificationsNotifier.value = notifs;
        NotificationService.instance.syncScheduledReminders();
      }
      final remoteRole = settings['userRole'] as String?;
      final remoteDomain = settings['interestedDomain'] as String?;
      if (remoteRole != null &&
          remoteRole.isNotEmpty &&
          remoteDomain != null &&
          remoteDomain.isNotEmpty) {
        await LocalSessionService.instance.saveOnboardingProfile(
          userId: uid,
          role: remoteRole,
          domain: remoteDomain,
        );
      }
    }
  }

  void updateUserProfile(UserProfile newProfile) {
    _repository.updateUserProfile(newProfile);
    _profileNotifier.value = newProfile;
    ApiService.instance.updateUserProfile(newProfile);
  }

  void updateLearningPreferences(LearningPreferences newPrefs) {
    _repository.updateLearningPreferences(newPrefs);
    _preferencesNotifier.value = newPrefs;
    ApiService.instance.updateUserSettings(learningPreferences: newPrefs);
  }

  Future<void> saveOnboardingPreferences({
    required int userId,
    required String role,
    required String domain,
    required LearningPreferences newPrefs,
  }) async {
    _repository.updateLearningPreferences(newPrefs);
    _preferencesNotifier.value = newPrefs;
    await LocalSessionService.instance.saveOnboardingProfile(
      userId: userId,
      role: role,
      domain: domain,
    );
    await ApiService.instance.updateUserSettings(
      userId: userId,
      userRole: role,
      interestedDomain: domain,
      learningPreferences: newPrefs,
    );
  }

  void updateNotificationSettings(NotificationSettings newSettings) {
    _repository.updateNotificationSettings(newSettings);
    _notificationsNotifier.value = newSettings;
    ApiService.instance.updateUserSettings(notificationSettings: newSettings);
    NotificationService.instance.syncScheduledReminders();
  }

  void setThemeMode(ThemeMode mode) {
    final normalized = mode == ThemeMode.system ? ThemeMode.light : mode;
    _repository.updateThemeMode(normalized);
    _themeModeNotifier.value = normalized;
    LocalSessionService.instance.saveThemeMode(normalized);
    ApiService.instance.updateUserSettings(themeMode: normalized.name);
  }

  /// Auto-calculates Learning Level (Beginner / Intermediate / Advanced) from
  /// quiz scores, roadmap milestone progress, and daily practice performance.
  String calculateLearningLevel() {
    final courses = CourseTrackingService.instance.enrolledCourses;
    final assessments = AssessmentService.instance.history;
    final dailyQuestions = DailyPracticeService.instance.subjectPractices
        .expand((s) => s.questions)
        .toList();

    final quizScores = <double>[
      ...courses.where((c) => c.quizScore != null).map((c) => c.quizScore!.toDouble()),
      ...assessments.map((a) => a.percentage),
    ];
    final avgQuiz = quizScores.isEmpty
        ? 0.0
        : quizScores.reduce((a, b) => a + b) / quizScores.length;

    final avgProgress = courses.isEmpty
        ? 0.0
        : (courses.map((c) => c.progressPercentage).reduce((a, b) => a + b) /
                courses.length) *
            100.0;

    final answeredDaily = dailyQuestions.where((q) => q.attempted).toList();
    final dailyAccuracy = answeredDaily.isEmpty
        ? 0.0
        : (answeredDaily.where((q) => q.isCorrect == true).length /
                answeredDaily.length) *
            100.0;

    final compositeScore = (avgQuiz * 0.5) + (avgProgress * 0.3) + (dailyAccuracy * 0.2);

    if (quizScores.isEmpty && courses.isEmpty && answeredDaily.isEmpty) {
      return 'Beginner';
    }
    if (compositeScore >= 75.0 && (courses.any((c) => c.progressPercentage >= 0.5) || avgQuiz >= 80.0)) {
      return 'Advanced';
    }
    if (compositeScore >= 40.0 || avgQuiz >= 50.0 || answeredDaily.length >= 3) {
      return 'Intermediate';
    }
    return 'Beginner';
  }

  void recalculateLearningLevel() {
    final level = calculateLearningLevel();
    final current = _preferencesNotifier.value;
    if (current.experienceLevel != level) {
      updateLearningPreferences(current.copyWith(experienceLevel: level));
    }
  }

  void setLanguage(String lang) {
    _repository.updateLanguage(lang);
    _languageNotifier.value = lang;
    LocalSessionService.instance.saveLanguage(lang);
    ApiService.instance.updateUserSettings(language: lang);
  }

  Future<void> setFontScale(double scale) async {
    _fontScaleNotifier.value = scale;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_fontScaleKey, scale);
    } catch (_) {}
  }

  /// Clears all learning/roadmap/quiz/daily practice data locally and in the backend database.
  Future<bool> clearTemporaryCache() async {
    final coursesToRemove = List.of(CourseTrackingService.instance.enrolledCourses);
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {}
    try {
      CourseTrackingService.instance.clearAllCourses();
      AssessmentService.instance.clearHistory();
      await DailyPracticeService.instance.clearAllLocalPractice();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('quiz_pdf_reports_v1');
      final currentProfile = _profileNotifier.value;
      final clearedProfile = currentProfile.copyWith(
        selectedSkills: const [],
        activeRoadmap: '',
      );
      _repository.updateUserProfile(clearedProfile);
      _profileNotifier.value = clearedProfile;
      ApiService.instance.updateUserProfile(clearedProfile);
      recalculateLearningLevel();
    } catch (_) {}

    final clearedServer = await ApiService.instance.clearServerCache();
    if (!clearedServer && coursesToRemove.isNotEmpty) {
      // Fallback to existing DELETE /api/roadmaps if /api/cache/clear is not yet deployed
      for (final c in coursesToRemove) {
        await ApiService.instance.unenrollCourse(
          courseId: c.id,
          title: c.title,
        );
      }
    }
    return clearedServer;
  }

  void deleteLocalAccountData() {
    LocalSessionService.instance.clearSession();
    ApiService.instance.setCurrentUserId(1);
    ApiService.instance.setAuthToken(null);
    _repository.resetAll();
    _profileNotifier.value = _repository.userProfile;
    _preferencesNotifier.value = _repository.learningPreferences;
    _notificationsNotifier.value = _repository.notificationSettings;
    _themeModeNotifier.value = _repository.themeMode;
    _languageNotifier.value = _repository.language;
  }

  void clearAllLocalData() {
    deleteLocalAccountData();
    AssessmentService.instance.clearHistory();
    CourseTrackingService.instance.clearAllCourses();
  }

  /// Permanently deletes the user's account in MySQL and clears all local & Google session data.
  Future<bool> deleteAccountEverywhere() async {
    final deletedRemote = await ApiService.instance.deleteAccount();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    clearAllLocalData();
    return deletedRemote;
  }
}
