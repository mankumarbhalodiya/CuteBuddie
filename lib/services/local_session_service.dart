import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists lightweight user session & last settings locally on the device.
class LocalSessionService {
  LocalSessionService._internal();
  static final LocalSessionService instance = LocalSessionService._internal();

  static const _kUserId = 'session_user_id';
  static const _kUsername = 'session_username';
  static const _kEmail = 'session_email';
  static const _kAuthToken = 'session_auth_token';
  static const _kIsLoggedIn = 'session_is_logged_in';
  static const _kThemeMode = 'settings_theme_mode';
  static const _kLanguage = 'settings_language';
  static const _kApiBaseUrl = 'api_base_url';

  int _userId = 1;
  bool _isLoggedIn = false;
  String? _username;
  String? _email;
  String? _authToken;
  ThemeMode _themeMode = ThemeMode.system;
  String _language = 'English';
  String? _apiBaseUrl;

  int get userId => _userId;
  bool get isLoggedIn => _isLoggedIn;
  String? get username => _username;
  String? get email => _email;
  String? get authToken => _authToken;
  ThemeMode get themeMode => _themeMode;
  String get language => _language;
  String? get apiBaseUrl => _apiBaseUrl;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getInt(_kUserId) ?? 1;
      _isLoggedIn = prefs.getBool(_kIsLoggedIn) ?? false;
      _username = prefs.getString(_kUsername);
      _email = prefs.getString(_kEmail);
      _authToken = prefs.getString(_kAuthToken);
      _language = prefs.getString(_kLanguage) ?? 'English';
      _apiBaseUrl = prefs.getString(_kApiBaseUrl);

      final themeName = prefs.getString(_kThemeMode);
      if (themeName != null) {
        _themeMode = ThemeMode.values.firstWhere(
          (m) => m.name == themeName,
          orElse: () => ThemeMode.system,
        );
      }
    } catch (e) {
      debugPrint('[LocalSessionService] init skipped: $e');
    }
  }

  Future<void> saveUserSession({
    required int userId,
    required String username,
    required String email,
    String? authToken,
  }) async {
    _userId = userId;
    _username = username;
    _email = email;
    if (authToken != null) _authToken = authToken;
    _isLoggedIn = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kUserId, userId);
      await prefs.setString(_kUsername, username);
      await prefs.setString(_kEmail, email);
      if (authToken != null) {
        await prefs.setString(_kAuthToken, authToken);
      }
      await prefs.setBool(_kIsLoggedIn, true);
    } catch (e) {
      debugPrint('[LocalSessionService] saveUserSession error: $e');
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeMode, mode.name);
    } catch (e) {
      debugPrint('[LocalSessionService] saveThemeMode error: $e');
    }
  }

  Future<void> saveLanguage(String lang) async {
    _language = lang;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLanguage, lang);
    } catch (e) {
      debugPrint('[LocalSessionService] saveLanguage error: $e');
    }
  }

  Future<void> saveApiBaseUrl(String url) async {
    _apiBaseUrl = url;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kApiBaseUrl, url);
    } catch (e) {
      debugPrint('[LocalSessionService] saveApiBaseUrl error: $e');
    }
  }

  Future<void> clearSession() async {
    _userId = 1;
    _isLoggedIn = false;
    _username = null;
    _email = null;
    _authToken = null;
    _themeMode = ThemeMode.system;
    _language = 'English';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kUserId);
      await prefs.remove(_kUsername);
      await prefs.remove(_kEmail);
      await prefs.remove(_kAuthToken);
      await prefs.remove(_kIsLoggedIn);
      await prefs.remove(_kThemeMode);
      await prefs.remove(_kLanguage);
    } catch (e) {
      debugPrint('[LocalSessionService] clearSession error: $e');
    }
  }
}

