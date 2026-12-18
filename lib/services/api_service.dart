import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';
import '../models/learning_preferences.dart';
import '../models/notification_settings.dart';

class ApiService {
  ApiService._internal();
  static final ApiService instance = ApiService._internal();

  /// Default backend URL determination
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:5000/api';
    }
    try {
      if (Platform.isAndroid) {
        // Android emulator loopback alias to host machine
        return 'http://10.0.2.2:5000/api';
      }
    } catch (_) {
      // Platform not supported or web
    }
    return 'http://localhost:5000/api';
  }

  String _baseUrl = defaultBaseUrl;
  String get baseUrl => _baseUrl;

  void setBaseUrl(String url) {
    _baseUrl = url.endsWith('/') ? '${url.substring(0, url.length - 1)}/api' : url;
  }

  final http.Client _client = http.Client();

  // Headers helper
  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  // -------------------------------------------------------------
  // Health Check
  // -------------------------------------------------------------
  Future<bool> checkHealth() async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] Health check failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // User Profile
  // -------------------------------------------------------------
  Future<UserProfile?> fetchUserProfile([int userId = 1]) async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/profile/$userId'), headers: _headers)
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return UserProfile.fromMap(data);
      }
    } catch (e) {
      debugPrint('[ApiService] fetchUserProfile failed: $e');
    }
    return null;
  }

  Future<bool> updateUserProfile(UserProfile profile, [int userId = 1]) async {
    try {
      final response = await _client
          .put(
            Uri.parse('$_baseUrl/profile/$userId'),
            headers: _headers,
            body: jsonEncode(profile.toMap()),
          )
          .timeout(const Duration(seconds: 4));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateUserProfile failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // Settings & Preferences
  // -------------------------------------------------------------
  Future<Map<String, dynamic>?> fetchUserSettings([int userId = 1]) async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/settings/$userId'), headers: _headers)
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] fetchUserSettings failed: $e');
    }
    return null;
  }

  Future<bool> updateUserSettings({
    int userId = 1,
    String? themeMode,
    String? language,
    LearningPreferences? learningPreferences,
    NotificationSettings? notificationSettings,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (themeMode != null) payload['themeMode'] = themeMode;
      if (language != null) payload['language'] = language;
      if (learningPreferences != null) {
        payload['learningPreferences'] = learningPreferences.toMap();
      }
      if (notificationSettings != null) {
        payload['notificationSettings'] = notificationSettings.toMap();
      }

      final response = await _client
          .put(
            Uri.parse('$_baseUrl/settings/$userId'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 4));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateUserSettings failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // Enrolled Courses & Roadmaps
  // -------------------------------------------------------------
  Future<List<Map<String, dynamic>>?> fetchEnrolledCourses([int userId = 1]) async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/courses/$userId'), headers: _headers)
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List;
        return list.map((item) => item as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] fetchEnrolledCourses failed: $e');
    }
    return null;
  }

  Future<bool> enrollCourse({
    required String courseId,
    required String title,
    required String languageName,
    required String category,
    required String description,
    String difficulty = 'Beginner to Advanced',
    int totalEstimatedHours = 72,
    bool isActive = false,
    int userId = 1,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/courses/enroll'),
            headers: _headers,
            body: jsonEncode({
              'id': courseId,
              'userId': userId,
              'title': title,
              'languageName': languageName,
              'category': category,
              'description': description,
              'difficulty': difficulty,
              'totalEstimatedHours': totalEstimatedHours,
              'isActive': isActive,
            }),
          )
          .timeout(const Duration(seconds: 4));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] enrollCourse failed: $e');
      return false;
    }
  }

  Future<bool> updateMilestoneProgress({
    required String courseId,
    required List<int> completedPhaseIndices,
    int userId = 1,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/courses/progress'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId,
              'courseId': courseId,
              'completedPhaseIndices': completedPhaseIndices,
            }),
          )
          .timeout(const Duration(seconds: 4));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateMilestoneProgress failed: $e');
      return false;
    }
  }

  Future<bool> saveQuizScore({
    required String courseId,
    required int quizScore,
    required int quizEarnedPoints,
    required int quizTotalPoints,
    required String quizLevel,
    int userId = 1,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/courses/quiz'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId,
              'courseId': courseId,
              'quizScore': quizScore,
              'quizEarnedPoints': quizEarnedPoints,
              'quizTotalPoints': quizTotalPoints,
              'quizLevel': quizLevel,
            }),
          )
          .timeout(const Duration(seconds: 4));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] saveQuizScore failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // Assessments
  // -------------------------------------------------------------
  Future<bool> saveAssessmentResult({
    required String assessmentId,
    required String title,
    required String category,
    required int scorePercentage,
    required int earnedPoints,
    required int totalPoints,
    required String level,
    List<Map<String, dynamic>>? topicBreakdown,
    int userId = 1,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/assessments/submit'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId,
              'assessmentId': assessmentId,
              'title': title,
              'category': category,
              'scorePercentage': scorePercentage,
              'earnedPoints': earnedPoints,
              'totalPoints': totalPoints,
              'level': level,
              'topicBreakdown': topicBreakdown ?? [],
            }),
          )
          .timeout(const Duration(seconds: 4));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] saveAssessmentResult failed: $e');
      return false;
    }
  }
}
