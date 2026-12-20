import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/learning_preferences.dart';
import '../models/notification_settings.dart';
import '../models/user_profile.dart';
import '../repositories/settings_repository.dart';
import 'api_service.dart';
import 'assessment_service.dart';
import 'course_tracking_service.dart';
import 'local_session_service.dart';

class SettingsService {
  SettingsService._internal() {
    _profileNotifier = ValueNotifier<UserProfile>(_repository.userProfile);
    _preferencesNotifier = ValueNotifier<LearningPreferences>(_repository.learningPreferences);
    _notificationsNotifier = ValueNotifier<NotificationSettings>(_repository.notificationSettings);
    _themeModeNotifier = ValueNotifier<ThemeMode>(_repository.themeMode);
    _languageNotifier = ValueNotifier<String>(_repository.language);
  }

  static final SettingsService instance = SettingsService._internal();
  final SettingsRepository _repository = SettingsRepository.instance;

  late final ValueNotifier<UserProfile> _profileNotifier;
  late final ValueNotifier<LearningPreferences> _preferencesNotifier;
  late final ValueNotifier<NotificationSettings> _notificationsNotifier;
  late final ValueNotifier<ThemeMode> _themeModeNotifier;
  late final ValueNotifier<String> _languageNotifier;

  ValueNotifier<UserProfile> get profileNotifier => _profileNotifier;
  ValueNotifier<LearningPreferences> get preferencesNotifier => _preferencesNotifier;
  ValueNotifier<NotificationSettings> get notificationsNotifier => _notificationsNotifier;
  ValueNotifier<ThemeMode> get themeModeNotifier => _themeModeNotifier;
  ValueNotifier<String> get languageNotifier => _languageNotifier;

  UserProfile get userProfile => _profileNotifier.value;
  LearningPreferences get learningPreferences => _preferencesNotifier.value;
  NotificationSettings get notificationSettings => _notificationsNotifier.value;
  ThemeMode get themeMode => _themeModeNotifier.value;
  String get language => _languageNotifier.value;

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
        final mode = ThemeMode.values.firstWhere(
          (m) => m.name == settings['themeMode'],
          orElse: () => ThemeMode.system,
        );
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
  }

  void setThemeMode(ThemeMode mode) {
    _repository.updateThemeMode(mode);
    _themeModeNotifier.value = mode;
    LocalSessionService.instance.saveThemeMode(mode);
    ApiService.instance.updateUserSettings(themeMode: mode.name);
  }

  void setLanguage(String lang) {
    _repository.updateLanguage(lang);
    _languageNotifier.value = lang;
    LocalSessionService.instance.saveLanguage(lang);
    ApiService.instance.updateUserSettings(language: lang);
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
