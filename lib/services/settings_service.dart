import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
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
import 'quiz_report_service.dart';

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
  static const String _avatarKeyPrefix = 'profile_avatar_v1_';
  static const String _pendingProfileKeyPrefix = 'profile_pending_upload_v1_';
  static const String _prefsKeyPrefix = 'learning_prefs_v1_';
  static const String _notifsKeyPrefix = 'notif_settings_v1_';
  final SettingsRepository _repository = SettingsRepository.instance;
  DateTime? _lastProfileEditAt;
  bool _pendingProfileUpload = false;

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
      String? cachedAvatar;
      bool pendingUpload = false;
      try {
        final prefs = await SharedPreferences.getInstance();
        cachedAvatar = prefs.getString('$_avatarKeyPrefix${session.userId}');
        pendingUpload = prefs.getBool('$_pendingProfileKeyPrefix${session.userId}') ?? false;
        final rawPrefs = prefs.getString('$_prefsKeyPrefix${session.userId}');
        if (rawPrefs != null && rawPrefs.isNotEmpty) {
          final parsedPrefs = LearningPreferences.fromMap(
            Map<String, dynamic>.from(jsonDecode(rawPrefs) as Map),
          );
          _repository.updateLearningPreferences(parsedPrefs);
          _preferencesNotifier.value = parsedPrefs;
        }
        final rawNotifs = prefs.getString('$_notifsKeyPrefix${session.userId}');
        if (rawNotifs != null && rawNotifs.isNotEmpty) {
          final parsedNotifs = NotificationSettings.fromMap(
            Map<String, dynamic>.from(jsonDecode(rawNotifs) as Map),
          );
          _repository.updateNotificationSettings(parsedNotifs);
          _notificationsNotifier.value = parsedNotifs;
        }
      } catch (_) {}
      final updated = _repository.userProfile.copyWith(
        username: session.username ?? _repository.userProfile.username,
        email: session.email,
        avatarUrl: (cachedAvatar != null && cachedAvatar.isNotEmpty)
            ? cachedAvatar
            : _repository.userProfile.avatarUrl,
      );
      _repository.updateUserProfile(updated);
      _profileNotifier.value = updated;
      _pendingProfileUpload = pendingUpload;
    }
  }

  Future<void> _setPendingProfileUpload(int userId, bool pending) async {
    _pendingProfileUpload = pending;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (pending) {
        await prefs.setBool('$_pendingProfileKeyPrefix$userId', true);
      } else {
        await prefs.remove('$_pendingProfileKeyPrefix$userId');
      }
    } catch (_) {}
  }

  Future<void> _saveLocalAvatar(int userId, String avatarUrl) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_avatarKeyPrefix$userId', avatarUrl);
    } catch (_) {}
  }

  /// Loads profile and settings from backend MySQL if available
  Future<void> syncFromBackend([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    if (_pendingProfileUpload) {
      final pushed = await ApiService.instance.updateUserProfile(_profileNotifier.value, uid);
      if (pushed) {
        await _setPendingProfileUpload(uid, false);
      }
    }
    final profile = await ApiService.instance.fetchUserProfile(uid);
    if (profile != null) {
      // Avoid overwriting a just-edited local profile (e.g. returning from device image picker)
      final recentlyEdited = _lastProfileEditAt != null &&
          DateTime.now().difference(_lastProfileEditAt!) < const Duration(seconds: 15);
      if (!_pendingProfileUpload && !recentlyEdited) {
        final localAvatar = _profileNotifier.value.avatarUrl.trim();
        final remoteAvatar = profile.avatarUrl.trim();
        bool isFilePath(String v) =>
            !kIsWeb &&
            v.isNotEmpty &&
            !v.startsWith('preset:') &&
            !v.startsWith('http://') &&
            !v.startsWith('https://') &&
            !v.startsWith('data:image/');

        final hasValidLocalFile = isFilePath(localAvatar) && File(localAvatar).existsSync();
        final hasLocalInlineOrPreset = localAvatar.startsWith('data:image/') || localAvatar.startsWith('preset:');
        final remoteIsLocalMissing = isFilePath(remoteAvatar) && !File(remoteAvatar).existsSync();

        String resolvedAvatar;
        if (hasValidLocalFile && (remoteAvatar.isEmpty || remoteIsLocalMissing || remoteAvatar.startsWith('http'))) {
          resolvedAvatar = localAvatar;
        } else if (remoteAvatar.isNotEmpty && !remoteIsLocalMissing) {
          resolvedAvatar = remoteAvatar;
        } else if (hasValidLocalFile || hasLocalInlineOrPreset) {
          resolvedAvatar = localAvatar;
        } else {
          resolvedAvatar = localAvatar;
        }

        final merged = profile.copyWith(avatarUrl: resolvedAvatar);
        _repository.updateUserProfile(merged);
        _profileNotifier.value = merged;
        if (resolvedAvatar.isNotEmpty) {
          await _saveLocalAvatar(uid, resolvedAvatar);
        }
      }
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
        _saveLocalPrefs(uid, prefs);
      }
      if (settings['notificationSettings'] != null) {
        final notifs = NotificationSettings.fromMap(
          settings['notificationSettings'] as Map<String, dynamic>,
        );
        _repository.updateNotificationSettings(notifs);
        _notificationsNotifier.value = notifs;
        _saveLocalNotifs(uid, notifs);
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

  /// Applies authenticated user details on sign-in without overwriting a saved local device avatar.
  void applyAuthenticatedUser({
    required String username,
    required String email,
    String? remoteAvatarUrl,
  }) {
    final cur = _profileNotifier.value;
    final currentAvatar = cur.avatarUrl.trim();
    final hasLocalAvatar = currentAvatar.isNotEmpty &&
        (currentAvatar.startsWith('preset:') ||
            (!kIsWeb &&
                !currentAvatar.startsWith('http://') &&
                !currentAvatar.startsWith('https://') &&
                File(currentAvatar).existsSync()));
    final nextAvatar = hasLocalAvatar
        ? currentAvatar
        : ((remoteAvatarUrl != null && remoteAvatarUrl.trim().isNotEmpty)
            ? remoteAvatarUrl.trim()
            : currentAvatar);
    final updated = cur.copyWith(
      username: username,
      email: email,
      avatarUrl: nextAvatar,
    );
    _repository.updateUserProfile(updated);
    _profileNotifier.value = updated;
  }

  Future<bool> updateUserProfile(UserProfile newProfile) async {
    _lastProfileEditAt = DateTime.now();
    _repository.updateUserProfile(newProfile);
    _profileNotifier.value = newProfile;
    final uid = ApiService.instance.currentUserId;
    await _setPendingProfileUpload(uid, true);
    await _saveLocalAvatar(uid, newProfile.avatarUrl);
    final ok = await ApiService.instance.updateUserProfile(newProfile, uid);
    if (ok) {
      await _setPendingProfileUpload(uid, false);
    }
    return ok;
  }

  Future<void> _saveLocalPrefs(int userId, LearningPreferences lp) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefsKeyPrefix$userId', jsonEncode(lp.toMap()));
    } catch (_) {}
  }

  Future<void> _saveLocalNotifs(int userId, NotificationSettings ns) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_notifsKeyPrefix$userId', jsonEncode(ns.toMap()));
    } catch (_) {}
  }

  void updateLearningPreferences(LearningPreferences newPrefs) {
    _repository.updateLearningPreferences(newPrefs);
    _preferencesNotifier.value = newPrefs;
    _saveLocalPrefs(ApiService.instance.currentUserId, newPrefs);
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
    await _saveLocalPrefs(userId, newPrefs);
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
    _saveLocalNotifs(ApiService.instance.currentUserId, newSettings);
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
      await QuizReportService.instance.clearAllLocalReports();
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
    _pendingProfileUpload = false;
    _lastProfileEditAt = null;
    _repository.resetAll();
    _profileNotifier.value = _repository.userProfile;
    _preferencesNotifier.value = _repository.learningPreferences;
    _notificationsNotifier.value = _repository.notificationSettings;
    _themeModeNotifier.value = _repository.themeMode;
    _languageNotifier.value = _repository.language;
    AssessmentService.instance.resetInMemory();
    CourseTrackingService.instance.resetInMemory();
    QuizReportService.instance.resetInMemory();
    NotificationService.instance.cancelDailyReminder();
  }

  void clearAllLocalData() {
    deleteLocalAccountData();
    AssessmentService.instance.clearHistory();
    CourseTrackingService.instance.clearAllCourses();
    QuizReportService.instance.clearAllLocalReports();
  }

  /// Permanently deletes the user's account in MySQL and clears all local & Google session data.
  Future<bool> deleteAccountEverywhere() async {
    final deletedRemote = await ApiService.instance.deleteAccount();
    if (!deletedRemote) return false;
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    clearAllLocalData();
    return true;
  }
}
