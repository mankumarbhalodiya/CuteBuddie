import 'package:flutter/material.dart';
import '../models/learning_preferences.dart';
import '../models/notification_settings.dart';
import '../models/user_profile.dart';

class SettingsRepository {
  SettingsRepository._internal();
  static final SettingsRepository instance = SettingsRepository._internal();

  UserProfile _userProfile = const UserProfile();
  LearningPreferences _learningPreferences = const LearningPreferences();
  NotificationSettings _notificationSettings = const NotificationSettings();
  ThemeMode _themeMode = ThemeMode.system;
  String _language = 'English';

  UserProfile get userProfile => _userProfile;
  LearningPreferences get learningPreferences => _learningPreferences;
  NotificationSettings get notificationSettings => _notificationSettings;
  ThemeMode get themeMode => _themeMode;
  String get language => _language;

  void updateUserProfile(UserProfile profile) {
    _userProfile = profile;
  }

  void updateLearningPreferences(LearningPreferences prefs) {
    _learningPreferences = prefs;
  }

  void updateNotificationSettings(NotificationSettings settings) {
    _notificationSettings = settings;
  }

  void updateThemeMode(ThemeMode mode) {
    _themeMode = mode;
  }

  void updateLanguage(String lang) {
    _language = lang;
  }

  void resetAll() {
    _userProfile = const UserProfile();
    _learningPreferences = const LearningPreferences();
    _notificationSettings = const NotificationSettings();
    _themeMode = ThemeMode.system;
    _language = 'English';
  }
}
