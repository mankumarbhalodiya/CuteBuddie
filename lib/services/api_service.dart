import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';
import '../models/learning_preferences.dart';
import '../models/notification_settings.dart';

class ApiService {
  ApiService._internal();
  static final ApiService instance = ApiService._internal();

  /// Default backend URL determination.
  /// Override at build/run time with: `--dart-define=API_BASE_URL=http://<YOUR_IP>:5000/api`
  static String get defaultBaseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) return envUrl;
    return 'https://cutebuddie.onrender.com/api';
  }

  static const Duration _requestTimeout = Duration(seconds: 45);

  String _baseUrl = defaultBaseUrl;
  String get baseUrl => _baseUrl;

  int _currentUserId = 1;
  int get currentUserId => _currentUserId;

  String? _authToken;
  String? get authToken => _authToken;

  VoidCallback? onSessionExpired;
  bool _handlingSessionExpiry = false;

  void setCurrentUserId(int userId) {
    _currentUserId = userId;
  }

  void setAuthToken(String? token) {
    _authToken = token;
    if (token != null && token.isNotEmpty) {
      _handlingSessionExpiry = false;
    }
  }

  void _checkAuthStatus(http.Response response) {
    if (response.statusCode == 401 &&
        _authToken != null &&
        _authToken!.isNotEmpty &&
        !_handlingSessionExpiry) {
      _handlingSessionExpiry = true;
      onSessionExpired?.call();
    }
  }

  void setBaseUrl(String url) {
    _baseUrl = url.endsWith('/') ? '${url.substring(0, url.length - 1)}/api' : url;
  }

  final http.Client _client = http.Client();

  // Headers helper
  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null && _authToken!.isNotEmpty)
          'Authorization': 'Bearer $_authToken',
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
  // Authentication (Register & Login)
  // -------------------------------------------------------------
  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/register'),
            headers: _headers,
            body: jsonEncode({
              'username': username,
              'email': email,
              'password': password,
            }),
          )
          .timeout(_requestTimeout);

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        final user = data['user'] as Map<String, dynamic>;
        _currentUserId = (user['id'] as num).toInt();
        _authToken = data['token'] as String?;
        return {
          'success': true,
          'isNewUser': data['isNewUser'] == true,
          'token': _authToken,
          'user': user,
        };
      }
      return {'success': false, 'error': data['error'] ?? 'Registration failed'};
    } catch (e) {
      debugPrint('[ApiService] register failed: $e');
      return {'success': false, 'error': 'Cannot reach server'};
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/login'),
            headers: _headers,
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(_requestTimeout);

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        final user = data['user'] as Map<String, dynamic>;
        _currentUserId = (user['id'] as num).toInt();
        _authToken = data['token'] as String?;
        return {
          'success': true,
          'isNewUser': data['isNewUser'] == true,
          'token': _authToken,
          'user': user,
        };
      }
      return {'success': false, 'error': data['error'] ?? 'Invalid credentials'};
    } catch (e) {
      debugPrint('[ApiService] login failed: $e');
      return {'success': false, 'error': 'Cannot reach server'};
    }
  }

  Future<Map<String, dynamic>> loginWithGoogle({
    String? idToken,
    String? accessToken,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/auth/google'),
            headers: _headers,
            body: jsonEncode({
              'idToken': ?idToken,
              'accessToken': ?accessToken,
            }),
          )
          .timeout(_requestTimeout);

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        final user = data['user'] as Map<String, dynamic>;
        _currentUserId = (user['id'] as num).toInt();
        _authToken = data['token'] as String?;
        return {
          'success': true,
          'isNewUser': data['isNewUser'] == true,
          'token': _authToken,
          'user': user,
        };
      }
      return {'success': false, 'error': data['error'] ?? 'Google sign-in failed'};
    } catch (e) {
      debugPrint('[ApiService] loginWithGoogle failed: $e');
      return {'success': false, 'error': 'Cannot reach server'};
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/forgot-password'),
            headers: _headers,
            body: jsonEncode({'email': email.trim()}),
          )
          .timeout(_requestTimeout);

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Password reset link sent to your email.',
        };
      }
      return {'success': false, 'error': data['error'] ?? 'Failed to send reset link'};
    } catch (e) {
      debugPrint('[ApiService] forgotPassword failed: $e');
      return {'success': false, 'error': 'Cannot reach server'};
    }
  }

  Future<bool> deleteAccount([int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .delete(Uri.parse('$_baseUrl/account/$uid'), headers: _headers)
          .timeout(_requestTimeout);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] deleteAccount failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // User Profile
  // -------------------------------------------------------------
  Future<UserProfile?> fetchUserProfile([int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/profile/$uid'), headers: _headers)
          .timeout(_requestTimeout);

      _checkAuthStatus(response);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return UserProfile.fromMap(data);
      }
    } catch (e) {
      debugPrint('[ApiService] fetchUserProfile failed: $e');
    }
    return null;
  }

  Future<bool> updateUserProfile(UserProfile profile, [int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .put(
            Uri.parse('$_baseUrl/profile/$uid'),
            headers: _headers,
            body: jsonEncode(profile.toMap()),
          )
          .timeout(_requestTimeout);

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateUserProfile failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // Settings & Preferences
  // -------------------------------------------------------------
  Future<Map<String, dynamic>?> fetchUserSettings([int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/settings/$uid'), headers: _headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] fetchUserSettings failed: $e');
    }
    return null;
  }

  Future<bool> updateUserSettings({
    int? userId,
    String? themeMode,
    String? language,
    String? userRole,
    String? interestedDomain,
    LearningPreferences? learningPreferences,
    NotificationSettings? notificationSettings,
  }) async {
    final uid = userId ?? _currentUserId;
    try {
      final payload = <String, dynamic>{};
      if (themeMode != null) payload['themeMode'] = themeMode;
      if (language != null) payload['language'] = language;
      if (userRole != null) payload['userRole'] = userRole;
      if (interestedDomain != null) payload['interestedDomain'] = interestedDomain;
      if (learningPreferences != null) {
        payload['learningPreferences'] = learningPreferences.toMap();
      }
      if (notificationSettings != null) {
        payload['notificationSettings'] = notificationSettings.toMap();
      }

      final response = await _client
          .put(
            Uri.parse('$_baseUrl/settings/$uid'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateUserSettings failed: $e');
      return false;
    }
  }

  // -------------------------------------------------------------
  // Enrolled Courses & Roadmaps
  // -------------------------------------------------------------
  Future<List<Map<String, dynamic>>?> fetchEnrolledCourses([int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/roadmaps/$uid'), headers: _headers)
          .timeout(_requestTimeout);

      _checkAuthStatus(response);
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
    List<int> completedPhaseIndices = const [0],
    List<Map<String, dynamic>>? stages,
    bool isActive = false,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/roadmaps'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'title': title,
              'skillName': languageName.isNotEmpty ? languageName : title,
              'category': category,
              'level': difficulty,
              'isActive': isActive,
              'stages': ?stages,
            }),
          )
          .timeout(_requestTimeout);

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('[ApiService] enrollCourse failed: $e');
      return false;
    }
  }

  Future<bool> setActiveCourse({
    required String courseId,
    String? title,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/roadmaps'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'title': title ?? courseId,
              'skillName': title ?? courseId,
              'isActive': true,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] setActiveCourse failed: $e');
      return false;
    }
  }

  Future<bool> unenrollCourse({
    required String courseId,
    String? title,
    int? userId,
  }) async {
    try {
      final response = await _client
          .delete(
            Uri.parse('$_baseUrl/roadmaps'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'roadmapId': courseId,
              'title': title ?? courseId,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] unenrollCourse failed: $e');
      return false;
    }
  }

  Future<bool> updateMilestoneProgress({
    required String courseId,
    String? title,
    required List<int> completedPhaseIndices,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/roadmaps/stage-progress'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              if (int.tryParse(courseId) != null) 'roadmapId': int.parse(courseId),
              'title': title ?? courseId,
              'completedPhaseIndices': completedPhaseIndices,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateMilestoneProgress failed: $e');
      return false;
    }
  }

  Future<bool> saveQuizScore({
    required String courseId,
    String? title,
    String? category,
    required int quizScore,
    required int quizEarnedPoints,
    required int quizTotalPoints,
    required String quizLevel,
    int? userId,
  }) async {
    return saveAssessmentResult(
      assessmentId: courseId,
      title: (title != null && title.trim().isNotEmpty) ? title : courseId,
      category: category ?? 'General',
      scorePercentage: quizScore,
      earnedPoints: quizEarnedPoints,
      totalPoints: quizTotalPoints,
      level: quizLevel,
      userId: userId,
    );
  }

  // -------------------------------------------------------------
  // Assessments
  // -------------------------------------------------------------
  Future<List<Map<String, dynamic>>?> fetchAssessmentQuestions(
    String skillName,
  ) async {
    try {
      final uri = Uri.parse(
        '$_baseUrl/assessments/by-skill?skillName=${Uri.encodeQueryComponent(skillName)}',
      );
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.cast<Map<String, dynamic>>();
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchAssessmentQuestions failed: $e');
    }
    return null;
  }

  Future<bool> saveAssessmentResult({
    required String assessmentId,
    required String title,
    required String category,
    required int scorePercentage,
    required int earnedPoints,
    required int totalPoints,
    required String level,
    List<Map<String, dynamic>>? topicBreakdown,
    Map<String, dynamic>? details,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/assessments/submit'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'assessmentId': assessmentId,
              'title': title,
              'category': category,
              'scorePercentage': scorePercentage,
              'earnedPoints': earnedPoints,
              'totalPoints': totalPoints,
              'level': level,
              'topicBreakdown': topicBreakdown ?? [],
              'details': ?details,
            }),
          )
          .timeout(_requestTimeout);

      _checkAuthStatus(response);
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('[ApiService] saveAssessmentResult failed: $e');
      return false;
    }
  }

  Future<bool> clearAssessmentResults({String? title, int? userId}) async {
    try {
      final response = await _client
          .delete(
            Uri.parse('$_baseUrl/assessment-results'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
            }),
          )
          .timeout(_requestTimeout);
      _checkAuthStatus(response);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] clearAssessmentResults failed: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>?> fetchAssessmentResults([int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/assessment-results/$uid'),
            headers: _headers,
          )
          .timeout(_requestTimeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchAssessmentResults failed: $e');
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Daily Practice, Streak & Activity Calendar
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>?> fetchDailyPractice({
    required String dateIso,
    int? userId,
  }) async {
    try {
      final uid = userId ?? _currentUserId;
      final uri = Uri.parse('$_baseUrl/daily-practice?userId=$uid&date=$dateIso');
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] fetchDailyPractice failed: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> submitDailyPracticeAttempt({
    int? subjectId,
    required String subjectName,
    required int questionId,
    required String submittedAnswer,
    required bool isCorrect,
    required String activityDate,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/daily-practice/attempt'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'subjectId': ?subjectId,
              'subjectName': subjectName,
              'questionId': questionId,
              'submittedAnswer': submittedAnswer,
              'isCorrect': isCorrect,
              'activityDate': activityDate,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] submitDailyPracticeAttempt failed: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> fetchDailyPracticeCalendar({
    required String monthKey,
    int? userId,
  }) async {
    try {
      final uid = userId ?? _currentUserId;
      final uri = Uri.parse('$_baseUrl/daily-practice/calendar?userId=$uid&month=$monthKey');
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] fetchDailyPracticeCalendar failed: $e');
    }
    return null;
  }

  Future<List<Map<String, dynamic>>?> fetchQuizReports([int? userId]) async {
    final uid = userId ?? _currentUserId;
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/assessments/report?userId=$uid'),
            headers: _headers,
          )
          .timeout(_requestTimeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchQuizReports failed: $e');
    }
    return null;
  }

  Future<bool> saveQuizReport({
    required String subjectName,
    required String category,
    required int scorePercentage,
    required int earnedPoints,
    required int totalPoints,
    required String level,
    required Map<String, dynamic> report,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/assessments/report'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'subjectName': subjectName,
              'category': category,
              'scorePercentage': scorePercentage,
              'earnedPoints': earnedPoints,
              'totalPoints': totalPoints,
              'level': level,
              'report': report,
            }),
          )
          .timeout(const Duration(seconds: 12));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] saveQuizReport failed: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/change-password'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'currentPassword': currentPassword,
              'newPassword': newPassword,
            }),
          )
          .timeout(_requestTimeout);
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        if (data['token'] is String && (data['token'] as String).isNotEmpty) {
          _authToken = data['token'] as String;
        }
        return {
          'success': true,
          'token': data['token'],
          'message': data['message'] ?? 'Password updated successfully.',
        };
      }
      return {
        'success': false,
        'error': data['error'] ?? 'Could not update password.',
      };
    } catch (e) {
      debugPrint('[ApiService] changePassword failed: $e');
      return {'success': false, 'error': 'Cannot reach server'};
    }
  }

  Future<Map<String, dynamic>> submitSupportRequest({
    required String type,
    required String category,
    required String message,
    String? userEmail,
    String? userName,
    int? userId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/support'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId ?? _currentUserId,
              'type': type,
              'category': category,
              'message': message,
              'userEmail': userEmail ?? '',
              'userName': userName ?? '',
            }),
          )
          .timeout(_requestTimeout);
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'deliveredViaEmail': data['deliveredViaEmail'] == true,
          'message': data['message'] ?? 'Submitted to manbhalodiya22@gmail.com',
        };
      }
      return {
        'success': false,
        'error': data['error'] ?? 'Could not submit request.',
      };
    } catch (e) {
      debugPrint('[ApiService] submitSupportRequest failed: $e');
      return {'success': false, 'error': 'Cannot reach server'};
    }
  }

  Future<bool> clearServerCache([int? userId]) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/cache/clear'),
            headers: _headers,
            body: jsonEncode({'userId': userId ?? _currentUserId}),
          )
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] clearServerCache failed: $e');
      return false;
    }
  }
}
