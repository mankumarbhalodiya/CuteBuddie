import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/course_roadmap.dart';
import '../models/question.dart';
import '../repositories/assessment_repository.dart';
import 'api_service.dart';

class DailyQuestionItem {
  final String id;
  final int? dbQuestionId;
  final String question;
  final List<String> options;
  final int correctOptionIndex;
  final String difficulty; // Easy, Medium, Hard
  final String topic;
  final String explanation;
  final String? example;
  final String? constraint;
  final bool attempted;
  final int? submittedOptionIndex;
  final bool? isCorrect;

  const DailyQuestionItem({
    required this.id,
    this.dbQuestionId,
    required this.question,
    required this.options,
    required this.correctOptionIndex,
    required this.difficulty,
    required this.topic,
    required this.explanation,
    this.example,
    this.constraint,
    this.attempted = false,
    this.submittedOptionIndex,
    this.isCorrect,
  });

  DailyQuestionItem copyWith({
    bool? attempted,
    int? submittedOptionIndex,
    bool? isCorrect,
  }) {
    return DailyQuestionItem(
      id: id,
      dbQuestionId: dbQuestionId,
      question: question,
      options: options,
      correctOptionIndex: correctOptionIndex,
      difficulty: difficulty,
      topic: topic,
      explanation: explanation,
      example: example,
      constraint: constraint,
      attempted: attempted ?? this.attempted,
      submittedOptionIndex: submittedOptionIndex ?? this.submittedOptionIndex,
      isCorrect: isCorrect ?? this.isCorrect,
    );
  }
}

class DailySubjectPractice {
  final int? subjectId;
  final String subjectTitle;
  final String category;
  final String currentTopic;
  final int progressPercentage;
  final List<DailyQuestionItem> questions;

  const DailySubjectPractice({
    this.subjectId,
    required this.subjectTitle,
    required this.category,
    required this.currentTopic,
    required this.progressPercentage,
    required this.questions,
  });

  int get attemptedCount => questions.where((q) => q.attempted).length;
  int get totalCount => questions.length;
}

class DailyActivitySummary {
  final String date; // YYYY-MM-DD
  final int totalAttempts;
  final int correctAttempts;
  final List<String> subjectsPractised;

  const DailyActivitySummary({
    required this.date,
    required this.totalAttempts,
    required this.correctAttempts,
    required this.subjectsPractised,
  });

  int get incorrectAttempts =>
      (totalAttempts - correctAttempts).clamp(0, totalAttempts);

  Map<String, dynamic> toJson() => {
        'date': date,
        'totalAttempts': totalAttempts,
        'correctAttempts': correctAttempts,
        'subjectsPractised': subjectsPractised,
      };

  factory DailyActivitySummary.fromJson(Map<String, dynamic> json) {
    return DailyActivitySummary(
      date: (json['date'] as String?) ?? '',
      totalAttempts: (json['totalAttempts'] as num?)?.toInt() ?? 0,
      correctAttempts: (json['correctAttempts'] as num?)?.toInt() ?? 0,
      subjectsPractised:
          ((json['subjectsPractised'] as List?) ?? const [])
              .map((e) => e.toString())
              .toList(),
    );
  }
}

class AchievementBadge {
  final String badgeType; // streak_7, streak_15, streak_30
  final int milestoneDays;
  final String title;
  final String description;
  final DateTime earnedAt;

  const AchievementBadge({
    required this.badgeType,
    required this.milestoneDays,
    required this.title,
    required this.description,
    required this.earnedAt,
  });

  Map<String, dynamic> toJson() => {
        'badgeType': badgeType,
        'milestoneDays': milestoneDays,
        'title': title,
        'description': description,
        'earnedAt': earnedAt.toIso8601String(),
      };

  factory AchievementBadge.fromJson(Map<String, dynamic> json) {
    final type = (json['badgeType'] as String?) ?? 'streak_7';
    final days = (json['milestoneDays'] as num?)?.toInt() ??
        (type == 'streak_30'
            ? 30
            : type == 'streak_15'
                ? 15
                : 7);
    return AchievementBadge(
      badgeType: type,
      milestoneDays: days,
      title: (json['title'] as String?) ?? '$days-Day Streak Badge',
      description: (json['description'] as String?) ??
          'Practised $days consecutive days across your subjects.',
      earnedAt: DateTime.tryParse(json['earnedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class DailyAttemptResult {
  final bool isCorrect;
  final int correctOptionIndex;
  final String explanation;
  final List<AchievementBadge> newlyUnlockedBadges;

  const DailyAttemptResult({
    required this.isCorrect,
    required this.correctOptionIndex,
    required this.explanation,
    required this.newlyUnlockedBadges,
  });
}

class DailyPracticeService extends ChangeNotifier {
  DailyPracticeService._();
  static final DailyPracticeService instance = DailyPracticeService._();

  static const String _prefsActivityKey = 'dp_activity_v1';
  static const String _prefsAttemptsKey = 'dp_attempts_v1';
  static const String _prefsBadgesKey = 'dp_badges_v1';
  static const String _prefsLongestKey = 'dp_longest_streak_v1';
  static const String _prefsPendingKey = 'dp_pending_attempts_v1';

  final Map<String, DailySubjectPractice> _subjects = {};
  final Map<String, DailyActivitySummary> _activityByDate = {};
  final Map<String, Map<String, int>> _submittedByDateAndSubject = {};
  final Map<String, AchievementBadge> _badges = {};
  final List<Map<String, dynamic>> _pendingAttempts = [];

  int _currentStreak = 0;
  int _longestStreak = 0;
  bool _isLoading = false;
  bool _localLoaded = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;
  int get currentStreak => _currentStreak;
  int get longestStreak => _longestStreak;
  int get totalActiveDays => _activityByDate.values.where((a) => a.totalAttempts > 0).length;
  int get totalQuestionsAttempted =>
      _activityByDate.values.fold(0, (sum, a) => sum + a.totalAttempts);

  List<DailySubjectPractice> get subjectPractices => _subjects.values.toList();

  Future<void> clearAllLocalPractice() async {
    _subjects.clear();
    _activityByDate.clear();
    _submittedByDateAndSubject.clear();
      _badges.clear();
      _pendingAttempts.clear();
      _currentStreak = 0;
      _longestStreak = 0;
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefsActivityKey);
        await prefs.remove(_prefsAttemptsKey);
        await prefs.remove(_prefsBadgesKey);
        await prefs.remove(_prefsLongestKey);
        await prefs.remove(_prefsPendingKey);
      } catch (_) {}
  }

  DailySubjectPractice ensurePracticeForCourse(EnrolledCourse course) {
    final key = course.title.toLowerCase();
    final existing = _subjects[key];
    if (existing != null && existing.questions.isNotEmpty) {
      return existing;
    }
    final built = _buildLocalSubjectPractice(
      course,
      formatLocalDate(DateTime.now()),
    );
    _subjects[key] = built;
    return built;
  }
  List<AchievementBadge> get earnedBadges => _badges.values.toList()
    ..sort((a, b) => a.milestoneDays.compareTo(b.milestoneDays));
  Map<String, DailyActivitySummary> get activityByDate =>
      Map.unmodifiable(_activityByDate);

  static String formatLocalDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatMonthKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  DailyActivitySummary? activityForDate(DateTime date) {
    return _activityByDate[formatLocalDate(date)];
  }

  bool isDateActive(DateTime date) {
    final rec = activityForDate(date);
    return rec != null && rec.totalAttempts > 0;
  }

  Future<void> initFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final actRaw = prefs.getString(_prefsActivityKey);
      if (actRaw != null && actRaw.isNotEmpty) {
        final decoded = jsonDecode(actRaw) as Map<String, dynamic>;
        _activityByDate.clear();
        decoded.forEach((k, v) {
          _activityByDate[k] = DailyActivitySummary.fromJson(
            Map<String, dynamic>.from(v as Map),
          );
        });
      }
      final attRaw = prefs.getString(_prefsAttemptsKey);
      if (attRaw != null && attRaw.isNotEmpty) {
        final decoded = jsonDecode(attRaw) as Map<String, dynamic>;
        _submittedByDateAndSubject.clear();
        decoded.forEach((k, v) {
          _submittedByDateAndSubject[k] = Map<String, int>.from(v as Map);
        });
      }
      final badgeRaw = prefs.getString(_prefsBadgesKey);
      if (badgeRaw != null && badgeRaw.isNotEmpty) {
        final decoded = jsonDecode(badgeRaw) as List<dynamic>;
        _badges.clear();
        for (final item in decoded) {
          final b = AchievementBadge.fromJson(Map<String, dynamic>.from(item as Map));
          _badges[b.badgeType] = b;
        }
      }
      _longestStreak = prefs.getInt(_prefsLongestKey) ?? 0;
      final pendingRaw = prefs.getString(_prefsPendingKey);
      if (pendingRaw != null && pendingRaw.isNotEmpty) {
        final decoded = jsonDecode(pendingRaw) as List<dynamic>;
        _pendingAttempts
          ..clear()
          ..addAll(decoded.map((e) => Map<String, dynamic>.from(e as Map)));
      }
      _localLoaded = true;
      _recomputeStreaks(DateTime.now());
    } catch (e) {
      _localLoaded = true;
      debugPrint('[DailyPracticeService] initFromLocal skipped: $e');
    }
  }

  Future<void> _persistLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final actMap = _activityByDate.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_prefsActivityKey, jsonEncode(actMap));
      await prefs.setString(_prefsAttemptsKey, jsonEncode(_submittedByDateAndSubject));
      await prefs.setString(
        _prefsBadgesKey,
        jsonEncode(_badges.values.map((b) => b.toJson()).toList()),
      );
      await prefs.setInt(_prefsLongestKey, _longestStreak);
      await prefs.setString(_prefsPendingKey, jsonEncode(_pendingAttempts));
    } catch (e) {
      debugPrint('[DailyPracticeService] persistLocal skipped: $e');
    }
  }

  /// Synchronizes Daily Practice for the given enrolled courses (local + TiDB Cloud).
  Future<void> syncForEnrolledCourses(
    List<EnrolledCourse> courses, {
    DateTime? now,
    bool fetchRemote = true,
  }) async {
    if (!_localLoaded && fetchRemote) {
      await initFromLocal();
    }
    final today = now ?? DateTime.now();
    final todayIso = formatLocalDate(today);

    if (courses.isEmpty) {
      _subjects.clear();
      _error = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    // Remove unenrolled subjects
    final activeKeys = courses.map((c) => c.title.toLowerCase()).toSet();
    _subjects.removeWhere((k, _) => !activeKeys.contains(k));

    // Populate locally first so UI is responsive immediately
    for (final course in courses) {
      final key = course.title.toLowerCase();
      _subjects[key] = _buildLocalSubjectPractice(course, todayIso);
    }

    if (fetchRemote) {
      await _flushPendingAttempts();
      try {
        final remote = await ApiService.instance.fetchDailyPractice(dateIso: todayIso);
        if (remote != null) {
          _applyRemoteDailyPractice(remote, courses, todayIso);
        }
        final cal = await ApiService.instance.fetchDailyPracticeCalendar(
          monthKey: formatMonthKey(today),
        );
        if (cal != null) {
          _applyRemoteCalendar(cal);
        }
      } catch (e) {
        _error = 'Showing offline daily practice.';
        debugPrint('[DailyPracticeService] remote sync failed: $e');
      }
    }

    _recomputeStreaks(today);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchMonthActivity(DateTime monthDate) async {
    try {
      final cal = await ApiService.instance.fetchDailyPracticeCalendar(
        monthKey: formatMonthKey(monthDate),
      );
      if (cal != null) {
        _applyRemoteCalendar(cal);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[DailyPracticeService] fetchMonthActivity failed: $e');
    }
  }

  void _applyRemoteCalendar(Map<String, dynamic> cal) {
    final days = cal['days'] as List? ?? const [];
    for (final raw in days) {
      final m = Map<String, dynamic>.from(raw as Map);
      final date = (m['date'] as String?) ?? '';
      if (date.isEmpty) continue;
      _activityByDate[date] = DailyActivitySummary.fromJson(m);
    }
  }

  void _applyRemoteDailyPractice(
    Map<String, dynamic> remote,
    List<EnrolledCourse> courses,
    String todayIso,
  ) {
    final remoteSubjects = remote['subjects'] as List? ?? const [];
    for (final raw in remoteSubjects) {
      final m = Map<String, dynamic>.from(raw as Map);
      final name = (m['subjectName'] as String?) ?? '';
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      final seenRemoteIds = <String>{};
      final qList = (m['questions'] as List? ?? const []).map((qRaw) {
        final q = Map<String, dynamic>.from(qRaw as Map);
        final qIdStr = q['id']?.toString() ?? '';
        if (qIdStr.isEmpty || !seenRemoteIds.add(qIdStr)) {
          return null;
        }
        final localAttKey = '$todayIso::$key';
        final localIdx = _submittedByDateAndSubject[localAttKey]?[qIdStr];
        final attempted = q['attempted'] == true || localIdx != null;
        final correctIdx = (q['correctOptionIndex'] as num?)?.toInt() ?? 0;
        final subIdx = int.tryParse(q['submittedAnswer']?.toString() ?? '') ?? localIdx;
        return DailyQuestionItem(
          id: qIdStr,
          dbQuestionId: int.tryParse(qIdStr),
          question: (q['question'] as String?) ?? '',
          options: ((q['options'] as List?) ?? const [])
              .map((o) => o.toString())
              .toList(),
          correctOptionIndex: correctIdx,
          difficulty: _capitalize((q['difficulty'] as String?) ?? 'Easy'),
          topic: (q['topic'] as String?) ?? name,
          explanation: (q['explanation'] as String?) ?? '',
          attempted: attempted,
          submittedOptionIndex: subIdx,
          isCorrect: q['isCorrect'] as bool? ??
              (subIdx != null ? subIdx == correctIdx : null),
        );
      }).whereType<DailyQuestionItem>().toList();

      if (qList.isNotEmpty) {
        _subjects[key] = DailySubjectPractice(
          subjectId: (m['subjectId'] as num?)?.toInt(),
          subjectTitle: name,
          category: (m['category'] as String?) ?? 'General',
          currentTopic: (m['currentTopic'] as String?) ?? name,
          progressPercentage: (m['progressPercentage'] as num?)?.toInt() ?? 0,
          questions: qList,
        );
      }
    }

    final remoteStreak = remote['streak'] as Map<String, dynamic>?;
    if (remoteStreak != null) {
      final rCurrent = (remoteStreak['currentStreak'] as num?)?.toInt() ?? 0;
      final rLongest = (remoteStreak['longestStreak'] as num?)?.toInt() ?? 0;
      if (rCurrent > _currentStreak) _currentStreak = rCurrent;
      if (rLongest > _longestStreak) _longestStreak = rLongest;
    }

    final remoteBadges = remote['badges'] as List? ?? const [];
    for (final raw in remoteBadges) {
      final m = Map<String, dynamic>.from(raw as Map);
      final badge = AchievementBadge.fromJson(m);
      _badges[badge.badgeType] = badge;
    }
  }

  DailySubjectPractice _buildLocalSubjectPractice(
    EnrolledCourse course,
    String todayIso,
  ) {
    final key = course.title.toLowerCase();
    final currentPhaseIdx = course.completedPhaseIndices.isEmpty
        ? 0
        : (course.completedPhaseIndices.reduce((a, b) => a > b ? a : b) + 1)
            .clamp(0, course.phases.length - 1);
    final currentTopic = course.phases.isNotEmpty
        ? course.phases[currentPhaseIdx].title
        : course.title;

    final pct = course.progressPercentage;
    final bank = AssessmentRepository.instance.getQuestionBankForSkill(
      course.title,
      course.category,
    );

    // Prevent advanced (Hard) questions before later roadmap stages (< 60%)
    final eligible = bank.where((q) {
      if (pct < 60 && q.difficulty == QuestionDifficulty.hard) return false;
      return true;
    }).toList();

    final pool = eligible.isNotEmpty ? eligible : bank;
    final daySeed = todayIso.hashCode.abs() + key.hashCode.abs();
    final selected = <DailyQuestionItem>[];
    final localAttKey = '$todayIso::$key';
    final submittedMap = _submittedByDateAndSubject[localAttKey] ?? const {};

    final seenIds = <String>{};
    for (int offset = 0; offset < pool.length && selected.length < 3; offset++) {
      final q = pool[(daySeed + offset * 7) % pool.length];
      if (!seenIds.add(q.id)) {
        // Fallback linear probe if step 7 hits a cycle on multiples of 7
        final fallback = pool[(daySeed + offset) % pool.length];
        if (!seenIds.add(fallback.id)) continue;
        final subIdx = submittedMap[fallback.id];
        selected.add(
          DailyQuestionItem(
            id: fallback.id,
            dbQuestionId: int.tryParse(fallback.id),
            question: fallback.question,
            options: fallback.options,
            correctOptionIndex: fallback.correctOptionIndex,
            difficulty: _difficultyLabel(fallback.difficulty),
            topic: fallback.topic.isNotEmpty ? fallback.topic : currentTopic,
            explanation: fallback.explanation,
            example: 'Focus area: $currentTopic (${course.title})',
            constraint: 'Select one best answer and tap Submit.',
            attempted: subIdx != null,
            submittedOptionIndex: subIdx,
            isCorrect: subIdx != null ? subIdx == fallback.correctOptionIndex : null,
          ),
        );
        continue;
      }
      final subIdx = submittedMap[q.id];
      selected.add(
        DailyQuestionItem(
          id: q.id,
          dbQuestionId: int.tryParse(q.id),
          question: q.question,
          options: q.options,
          correctOptionIndex: q.correctOptionIndex,
          difficulty: _difficultyLabel(q.difficulty),
          topic: q.topic.isNotEmpty ? q.topic : currentTopic,
          explanation: q.explanation,
          example: 'Focus area: $currentTopic (${course.title})',
          constraint: 'Select one best answer and tap Submit.',
          attempted: subIdx != null,
          submittedOptionIndex: subIdx,
          isCorrect: subIdx != null ? subIdx == q.correctOptionIndex : null,
        ),
      );
    }

    return DailySubjectPractice(
      subjectId: int.tryParse(course.id),
      subjectTitle: course.title,
      category: course.category,
      currentTopic: currentTopic,
      progressPercentage: pct,
      questions: selected,
    );
  }

  /// Records a submitted answer (correct OR incorrect counts as an active attempt).
  /// Opening a question without calling this method does NOT count.
  Future<DailyAttemptResult> submitAnswer({
    required String subjectTitle,
    required String questionId,
    required int selectedOptionIndex,
    DateTime? attemptDate,
    bool syncRemote = true,
  }) async {
    final now = DateTime.now();
    final targetDate = attemptDate ?? now;
    final targetIso = formatLocalDate(targetDate);
    final todayIso = formatLocalDate(now);

    // Do not count future dates
    if (targetIso.compareTo(todayIso) > 0) {
      return const DailyAttemptResult(
        isCorrect: false,
        correctOptionIndex: 0,
        explanation: 'Future dates cannot be logged.',
        newlyUnlockedBadges: [],
      );
    }

    final key = subjectTitle.toLowerCase();
    final practice = _subjects[key];
    if (practice == null) {
      return const DailyAttemptResult(
        isCorrect: false,
        correctOptionIndex: 0,
        explanation: '',
        newlyUnlockedBadges: [],
      );
    }

    final qIdx = practice.questions.indexWhere((q) => q.id == questionId);
    if (qIdx == -1) {
      return const DailyAttemptResult(
        isCorrect: false,
        correctOptionIndex: 0,
        explanation: '',
        newlyUnlockedBadges: [],
      );
    }

    final question = practice.questions[qIdx];
    final isCorrect = selectedOptionIndex == question.correctOptionIndex;
    final localAttKey = '$targetIso::$key';
    final alreadyAttemptedThisQuestion =
        _submittedByDateAndSubject[localAttKey]?.containsKey(questionId) ?? false;

    _submittedByDateAndSubject.putIfAbsent(localAttKey, () => <String, int>{});
    _submittedByDateAndSubject[localAttKey]![questionId] = selectedOptionIndex;

    final updatedQuestions = List<DailyQuestionItem>.from(practice.questions);
    updatedQuestions[qIdx] = question.copyWith(
      attempted: true,
      submittedOptionIndex: selectedOptionIndex,
      isCorrect: isCorrect,
    );
    _subjects[key] = DailySubjectPractice(
      subjectId: practice.subjectId,
      subjectTitle: practice.subjectTitle,
      category: practice.category,
      currentTopic: practice.currentTopic,
      progressPercentage: practice.progressPercentage,
      questions: updatedQuestions,
    );

    // Update daily global activity record (idempotent per question)
    final prevAct = _activityByDate[targetIso];
    if (prevAct == null) {
      _activityByDate[targetIso] = DailyActivitySummary(
        date: targetIso,
        totalAttempts: 1,
        correctAttempts: isCorrect ? 1 : 0,
        subjectsPractised: [practice.subjectTitle],
      );
    } else {
      final subjects = List<String>.from(prevAct.subjectsPractised);
      if (!subjects.contains(practice.subjectTitle)) {
        subjects.add(practice.subjectTitle);
      }
      _activityByDate[targetIso] = DailyActivitySummary(
        date: targetIso,
        totalAttempts:
            prevAct.totalAttempts + (alreadyAttemptedThisQuestion ? 0 : 1),
        correctAttempts: prevAct.correctAttempts +
            (!alreadyAttemptedThisQuestion && isCorrect ? 1 : 0),
        subjectsPractised: subjects,
      );
    }

    _recomputeStreaks(now);
    final newlyUnlocked = _checkAndUnlockBadges(now);
    await _persistLocal();
    notifyListeners();

    if (syncRemote) {
      final resolvedQId = question.dbQuestionId ??
          _stableOfflineQuestionId(practice.subjectTitle, question.id, question.question);
      final payload = <String, dynamic>{
        'subjectId': practice.subjectId,
        'subjectName': practice.subjectTitle,
        'questionId': resolvedQId,
        'submittedAnswer': selectedOptionIndex.toString(),
        'isCorrect': isCorrect,
        'activityDate': targetIso,
      };
      try {
        final res = await ApiService.instance.submitDailyPracticeAttempt(
          subjectId: practice.subjectId,
          subjectName: practice.subjectTitle,
          questionId: resolvedQId,
          submittedAnswer: selectedOptionIndex.toString(),
          isCorrect: isCorrect,
          activityDate: targetIso,
        );
        if (res == null) {
          _pendingAttempts.add(payload);
          await _persistLocal();
        }
      } catch (e) {
        _pendingAttempts.add(payload);
        await _persistLocal();
        debugPrint('[DailyPracticeService] remote submit queued: $e');
      }
    }

    return DailyAttemptResult(
      isCorrect: isCorrect,
      correctOptionIndex: question.correctOptionIndex,
      explanation: question.explanation,
      newlyUnlockedBadges: newlyUnlocked,
    );
  }

  int _stableOfflineQuestionId(String subjectTitle, String questionId, String questionText) {
    final parsed = int.tryParse(questionId);
    if (parsed != null && parsed > 0) return parsed;
    final seed = '${subjectTitle.toLowerCase().trim()}|$questionId|$questionText';
    int hash = 2166136261;
    for (final code in seed.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7FFFFFFF;
    }
    return 100000 + (hash % 900000000);
  }

  Future<void> _flushPendingAttempts() async {
    if (_pendingAttempts.isEmpty) return;
    final remaining = <Map<String, dynamic>>[];
    for (final item in List<Map<String, dynamic>>.from(_pendingAttempts)) {
      try {
        final res = await ApiService.instance.submitDailyPracticeAttempt(
          subjectId: (item['subjectId'] as num?)?.toInt(),
          subjectName: (item['subjectName'] as String?) ?? '',
          questionId: (item['questionId'] as num?)?.toInt() ?? 1,
          submittedAnswer: (item['submittedAnswer'] as String?) ?? '',
          isCorrect: item['isCorrect'] == true,
          activityDate: (item['activityDate'] as String?) ?? formatLocalDate(DateTime.now()),
        );
        if (res == null) {
          remaining.add(item);
        }
      } catch (_) {
        remaining.add(item);
      }
    }
    if (remaining.length != _pendingAttempts.length) {
      _pendingAttempts
        ..clear()
        ..addAll(remaining);
      await _persistLocal();
    }
  }

  void _recomputeStreaks(DateTime referenceNow) {
    final todayIso = formatLocalDate(referenceNow);
    final activeDates = _activityByDate.entries
        .where((e) => e.value.totalAttempts > 0 && e.key.compareTo(todayIso) <= 0)
        .map((e) => e.key)
        .toList()
      ..sort();

    if (activeDates.isEmpty) {
      _currentStreak = 0;
      return;
    }

    int longest = 1;
    int run = 1;
    for (int i = 1; i < activeDates.length; i++) {
      final prev = DateTime.parse(activeDates[i - 1]);
      final curr = DateTime.parse(activeDates[i]);
      if (curr.difference(prev).inDays == 1) {
        run++;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }
    if (longest > _longestStreak) _longestStreak = longest;

    final yesterdayIso = formatLocalDate(referenceNow.subtract(const Duration(days: 1)));
    final last = activeDates.last;
    if (last != todayIso && last != yesterdayIso) {
      _currentStreak = 0;
      return;
    }

    int current = 1;
    for (int i = activeDates.length - 2; i >= 0; i--) {
      final next = DateTime.parse(activeDates[i + 1]);
      final curr = DateTime.parse(activeDates[i]);
      if (next.difference(curr).inDays == 1) {
        current++;
      } else {
        break;
      }
    }
    _currentStreak = current;
  }

  List<AchievementBadge> _checkAndUnlockBadges(DateTime earnedAt) {
    final unlocked = <AchievementBadge>[];
    const milestones = [
      (7, 'streak_7', '7-Day Streak Badge', 'Completed 7 consecutive active days.'),
      (15, 'streak_15', '15-Day Streak Badge', 'Completed 15 consecutive active days.'),
      (30, 'streak_30', '30-Day Streak Badge', 'Completed 30 consecutive active days.'),
    ];

    for (final m in milestones) {
      if (_currentStreak >= m.$1 && !_badges.containsKey(m.$2)) {
        final badge = AchievementBadge(
          badgeType: m.$2,
          milestoneDays: m.$1,
          title: m.$3,
          description: m.$4,
          earnedAt: earnedAt,
        );
        _badges[m.$2] = badge;
        unlocked.add(badge);
      }
    }
    return unlocked;
  }

  @visibleForTesting
  void resetForTesting() {
    _subjects.clear();
    _activityByDate.clear();
    _submittedByDateAndSubject.clear();
    _badges.clear();
    _currentStreak = 0;
    _longestStreak = 0;
    _isLoading = false;
    _localLoaded = true;
    _error = null;
    notifyListeners();
  }

  static String _difficultyLabel(QuestionDifficulty d) {
    switch (d) {
      case QuestionDifficulty.easy:
        return 'Easy';
      case QuestionDifficulty.medium:
        return 'Medium';
      case QuestionDifficulty.hard:
        return 'Hard';
    }
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }
}
