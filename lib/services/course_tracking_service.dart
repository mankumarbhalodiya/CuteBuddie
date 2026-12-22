import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/course_roadmap.dart';
import '../models/language_resource.dart';
import '../models/skill_data.dart';
import '../models/subject_roadmap_data.dart';
import '../repositories/assessment_repository.dart';
import '../repositories/settings_repository.dart';
import 'api_service.dart';
import 'notification_service.dart';
import 'settings_service.dart';

class CourseTrackingService {
  CourseTrackingService._internal() {
    _initializeDefaultCourses();
  }

  static final CourseTrackingService instance = CourseTrackingService._internal();
  static const String _prefsKeyPrefix = 'enrolled_courses_v1_';
  static const String _pendingKeyPrefix = 'enrolled_courses_pending_v1_';
  static const String _pendingDeletePrefix = 'enrolled_courses_deletes_v1_';
  static const String _pendingProgressPrefix = 'enrolled_courses_progress_v1_';
  static const String _pendingResetPrefix = 'enrolled_courses_resets_v1_';

  final List<EnrolledCourse> _enrolledCourses = [];
  final Set<String> _pendingUploadKeys = {};
  final Set<String> _pendingDeleteTitles = {};
  final Set<String> _pendingProgressKeys = {};
  final Set<String> _pendingResetKeys = {};
  final ValueNotifier<List<EnrolledCourse>> enrolledCoursesNotifier =
      ValueNotifier<List<EnrolledCourse>>([]);
  final ValueNotifier<bool> isSyncingNotifier = ValueNotifier<bool>(false);
  int? _loadedUserId;

  String _storageKey(int userId) => '$_prefsKeyPrefix$userId';
  String _pendingKey(int userId) => '$_pendingKeyPrefix$userId';
  String _pendingDeleteKey(int userId) => '$_pendingDeletePrefix$userId';
  String _pendingProgressKey(int userId) => '$_pendingProgressPrefix$userId';
  String _pendingResetKey(int userId) => '$_pendingResetPrefix$userId';

  Future<void> initFromLocal([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    if (_loadedUserId == uid && _enrolledCourses.isNotEmpty) return;
    _loadedUserId = uid;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(uid));
      final pending = prefs.getStringList(_pendingKey(uid)) ?? const [];
      _pendingUploadKeys
        ..clear()
        ..addAll(pending);
      _pendingDeleteTitles
        ..clear()
        ..addAll(prefs.getStringList(_pendingDeleteKey(uid)) ?? const []);
      _pendingProgressKeys
        ..clear()
        ..addAll(prefs.getStringList(_pendingProgressKey(uid)) ?? const []);
      _pendingResetKeys
        ..clear()
        ..addAll(prefs.getStringList(_pendingResetKey(uid)) ?? const []);

      _enrolledCourses.clear();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List;
        for (final item in decoded) {
          if (item is Map) {
            final course = EnrolledCourse.fromJson(
              Map<String, dynamic>.from(item),
            );
            if (course.title.trim().isNotEmpty) {
              _enrolledCourses.add(course);
            }
          }
        }
      }
      enrolledCoursesNotifier.value = List.from(_enrolledCourses);
      final currentActive = activeCourse;
      if (currentActive != null) {
        _syncActiveSkill(currentActive);
      }
    } catch (e) {
      debugPrint('[CourseTrackingService] initFromLocal skipped: $e');
    }
  }

  Future<void> _persistLocal([int? userId]) async {
    final uid = userId ?? _loadedUserId ?? ApiService.instance.currentUserId;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_enrolledCourses.map((c) => c.toJson()).toList());
      await prefs.setString(_storageKey(uid), encoded);
      await prefs.setStringList(_pendingKey(uid), _pendingUploadKeys.toList());
      await prefs.setStringList(_pendingDeleteKey(uid), _pendingDeleteTitles.toList());
      await prefs.setStringList(_pendingProgressKey(uid), _pendingProgressKeys.toList());
      await prefs.setStringList(_pendingResetKey(uid), _pendingResetKeys.toList());
    } catch (e) {
      debugPrint('[CourseTrackingService] persistLocal skipped: $e');
    }
  }

  Future<void> _syncCourseToBackend(EnrolledCourse course, int uid) async {
    final key = course.title.toLowerCase().trim();
    _pendingUploadKeys.add(key);
    await _persistLocal(uid);

    final ok = await ApiService.instance.enrollCourse(
      courseId: course.id,
      title: course.title,
      languageName: course.languageName,
      category: course.category,
      description: course.description,
      difficulty: course.difficulty,
      totalEstimatedHours: course.totalEstimatedHours,
      completedPhaseIndices: course.completedPhaseIndices.toList(),
      stages: [
        for (int i = 0; i < course.phases.length; i++)
          {
            'title': course.phases[i].title,
            'description': course.phases[i].description,
            'status': course.completedPhaseIndices.contains(i) ? 'Completed' : 'Not Started',
          }
      ],
      isActive: course.isActive,
      userId: uid,
    );
    if (ok) {
      if (course.completedPhaseIndices.isNotEmpty) {
        await ApiService.instance.updateMilestoneProgress(
          courseId: course.id,
          title: course.title,
          completedPhaseIndices: course.completedPhaseIndices.toList(),
          userId: uid,
        );
      }
      _pendingUploadKeys.remove(key);
      await _persistLocal(uid);
    }
  }

  List<EnrolledCourse> get enrolledCourses => List.unmodifiable(_enrolledCourses);

  EnrolledCourse? get activeCourse =>
      _enrolledCourses.cast<EnrolledCourse?>().firstWhere(
            (c) => c?.isActive == true,
            orElse: () => _enrolledCourses.isNotEmpty ? _enrolledCourses.first : null,
          );

  bool isEnrolled(String skillTitle) {
    return _enrolledCourses.any(
      (c) => c.title.toLowerCase() == skillTitle.toLowerCase() ||
             c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    );
  }

  bool hasCompletedQuiz(String skillTitle) {
    final course = getEnrolledCourse(skillTitle);
    if (course != null && course.quizCompletedAt != null) {
      return true;
    }
    return AssessmentRepository.instance.getLatestResultForSkill(skillTitle) != null;
  }

  EnrolledCourse? getEnrolledCourse(String skillTitle) {
    try {
      return _enrolledCourses.firstWhere(
        (c) => c.title.toLowerCase() == skillTitle.toLowerCase() ||
               c.languageName.toLowerCase() == skillTitle.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  void enroll(String skillTitle) {
    if (isEnrolled(skillTitle)) return;

    final template = _buildCourseForSkill(skillTitle);
    final course = template.copyWith(
      enrolledAt: DateTime.now(),
      completedPhaseIndices: const {},
      isActive: _enrolledCourses.isEmpty,
    );

    _enrolledCourses.add(course);
    enrolledCoursesNotifier.value = List.from(_enrolledCourses);

    // Sync to user profile selected skills
    final currentProfile = SettingsRepository.instance.userProfile;
    final skills = List<String>.from(currentProfile.selectedSkills);
    if (!skills.any((s) => s.toLowerCase() == skillTitle.toLowerCase())) {
      skills.add(skillTitle);
      SettingsRepository.instance.updateUserProfile(
        currentProfile.copyWith(selectedSkills: skills),
      );
    }

    if (course.isActive) {
      _syncActiveSkill(course);
    }

    _syncCourseToBackend(course, ApiService.instance.currentUserId);
  }

  void enrollCustomCourse(EnrolledCourse course) {
    _enrolledCourses.removeWhere(
      (c) => c.title.toLowerCase() == course.title.toLowerCase() ||
             c.id == course.id,
    );

    // Make other courses inactive if this is active
    if (course.isActive) {
      for (int i = 0; i < _enrolledCourses.length; i++) {
        _enrolledCourses[i] = _enrolledCourses[i].copyWith(isActive: false);
      }
    }

    _enrolledCourses.insert(0, course);
    enrolledCoursesNotifier.value = List.from(_enrolledCourses);

    final currentProfile = SettingsRepository.instance.userProfile;
    final skills = List<String>.from(currentProfile.selectedSkills);
    if (!skills.any((s) => s.toLowerCase() == course.languageName.toLowerCase())) {
      skills.add(course.languageName);
    }
    SettingsRepository.instance.updateUserProfile(
      currentProfile.copyWith(
        selectedSkills: skills,
        activeRoadmap: course.title,
      ),
    );
    _syncActiveSkill(course);
    _syncCourseToBackend(course, ApiService.instance.currentUserId);
  }

  void unenroll(String skillTitle) {
    final removed = _enrolledCourses.where(
      (c) =>
          c.title.toLowerCase() == skillTitle.toLowerCase() ||
          c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    ).toList();

    _enrolledCourses.removeWhere(
      (c) =>
          c.title.toLowerCase() == skillTitle.toLowerCase() ||
          c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    );

    if (_enrolledCourses.isNotEmpty && !_enrolledCourses.any((c) => c.isActive)) {
      _enrolledCourses[0] = _enrolledCourses[0].copyWith(isActive: true);
      _syncActiveSkill(_enrolledCourses[0]);
      ApiService.instance.setActiveCourse(
        courseId: _enrolledCourses[0].id,
        title: _enrolledCourses[0].title,
      );
    } else if (_enrolledCourses.isEmpty) {
      final currentProfile = SettingsRepository.instance.userProfile;
      SettingsRepository.instance.updateUserProfile(
        currentProfile.copyWith(activeRoadmap: ''),
      );
    }

    final currentProfile = SettingsRepository.instance.userProfile;
    final remainingSkills = currentProfile.selectedSkills
        .where((s) => s.toLowerCase() != skillTitle.toLowerCase())
        .toList();
    if (remainingSkills.length != currentProfile.selectedSkills.length) {
      SettingsRepository.instance.updateUserProfile(
        currentProfile.copyWith(selectedSkills: remainingSkills),
      );
    }

    enrolledCoursesNotifier.value = List.from(_enrolledCourses);
    final uid = ApiService.instance.currentUserId;
    for (final c in removed) {
      final k = c.title.toLowerCase().trim();
      _pendingUploadKeys.remove(k);
      _pendingProgressKeys.remove(k);
      _pendingResetKeys.remove(k);
      _pendingDeleteTitles.add(c.title);
    }
    _persistLocal(uid);

    for (final course in removed) {
      ApiService.instance
          .unenrollCourse(
            courseId: course.id,
            title: course.title,
            userId: uid,
          )
          .then((ok) {
        if (ok) {
          _pendingDeleteTitles.remove(course.title);
          _persistLocal(uid);
        }
      });
    }
  }

  void togglePhaseCompletion(String skillTitle, int phaseIndex) {
    final index = _enrolledCourses.indexWhere(
      (c) => c.title.toLowerCase() == skillTitle.toLowerCase() ||
             c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    );
    if (index == -1) return;

    final current = _enrolledCourses[index];
    final updatedCompleted = Set<int>.from(current.completedPhaseIndices);

    if (updatedCompleted.contains(phaseIndex)) {
      updatedCompleted.remove(phaseIndex);
    } else {
      updatedCompleted.add(phaseIndex);
    }

    _enrolledCourses[index] = current.copyWith(
      completedPhaseIndices: updatedCompleted,
    );
    enrolledCoursesNotifier.value = List.from(_enrolledCourses);
    final uid = ApiService.instance.currentUserId;
    final pKey = _enrolledCourses[index].title.toLowerCase().trim();
    _pendingProgressKeys.add(pKey);
    _persistLocal(uid);
    ApiService.instance
        .updateMilestoneProgress(
          courseId: _enrolledCourses[index].id,
          title: _enrolledCourses[index].title,
          completedPhaseIndices: updatedCompleted.toList(),
          userId: uid,
        )
        .then((ok) {
      if (ok) {
        _pendingProgressKeys.remove(pKey);
        _persistLocal(uid);
      }
    });
    SettingsService.instance.recalculateLearningLevel();
    if (updatedCompleted.contains(phaseIndex)) {
      NotificationService.instance.notify(
        category: AppNotificationCategory.roadmapProgress,
        title: 'Module Completed',
        body: 'Completed a module in ${_enrolledCourses[index].title}.',
      );
      if (_enrolledCourses[index].progressPercentage >= 1.0) {
        NotificationService.instance.notify(
          category: AppNotificationCategory.achievement,
          title: 'Roadmap Completed!',
          body: 'You completed all modules in ${_enrolledCourses[index].title}!',
        );
      }
    }
  }

  void toggleTopicCompletion(String skillTitle, int phaseIndex, int topicIndex) {
    final index = _enrolledCourses.indexWhere(
      (c) => c.title.toLowerCase() == skillTitle.toLowerCase() ||
             c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    );
    if (index == -1) return;

    final current = _enrolledCourses[index];
    if (phaseIndex < 0 || phaseIndex >= current.phases.length) return;
    final topicCount = current.phases[phaseIndex].topics.length;
    if (topicIndex < 0 || topicIndex >= topicCount) return;

    final updatedPhases = Set<int>.from(current.completedPhaseIndices);
    final updatedTopics = Set<String>.from(current.completedTopicKeys);

    // If the whole phase was previously marked complete, expand its topics first
    if (updatedPhases.contains(phaseIndex)) {
      for (int t = 0; t < topicCount; t++) {
        updatedTopics.add('$phaseIndex:$t');
      }
      updatedPhases.remove(phaseIndex);
    }

    final key = '$phaseIndex:$topicIndex';
    if (updatedTopics.contains(key)) {
      updatedTopics.remove(key);
    } else {
      updatedTopics.add(key);
    }

    // Check if all topics in this phase are now completed
    bool allDone = topicCount > 0;
    for (int t = 0; t < topicCount; t++) {
      if (!updatedTopics.contains('$phaseIndex:$t')) {
        allDone = false;
        break;
      }
    }
    if (allDone) {
      updatedPhases.add(phaseIndex);
    }

    _enrolledCourses[index] = current.copyWith(
      completedPhaseIndices: updatedPhases,
      completedTopicKeys: updatedTopics,
    );
    enrolledCoursesNotifier.value = List.from(_enrolledCourses);
    final uid = ApiService.instance.currentUserId;
    final pKey = _enrolledCourses[index].title.toLowerCase().trim();
    _pendingProgressKeys.add(pKey);
    _persistLocal(uid);
    ApiService.instance
        .updateMilestoneProgress(
          courseId: _enrolledCourses[index].id,
          title: _enrolledCourses[index].title,
          completedPhaseIndices: updatedPhases.toList(),
          userId: uid,
        )
        .then((ok) {
      if (ok) {
        _pendingProgressKeys.remove(pKey);
        _persistLocal(uid);
      }
    });
    SettingsService.instance.recalculateLearningLevel();
    if (allDone) {
      NotificationService.instance.notify(
        category: AppNotificationCategory.roadmapProgress,
        title: 'Module Completed',
        body: 'Completed ${current.phases[phaseIndex].title} in ${current.title}.',
      );
    }
  }

  void updateQuizResult({
    required String skillTitle,
    required int earnedPoints,
    required int totalPoints,
    required int percentage,
    required String level,
  }) {
    final index = _enrolledCourses.indexWhere(
      (c) => c.title.toLowerCase() == skillTitle.toLowerCase() ||
             c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    );

    if (index != -1) {
      final current = _enrolledCourses[index];
      _enrolledCourses[index] = current.copyWith(
        quizEarnedPoints: earnedPoints,
        quizTotalPoints: totalPoints,
        quizScore: percentage,
        quizLevel: level,
        quizCompletedAt: DateTime.now(),
      );
    } else {
      // Auto-enroll if quiz completed for a new skill
      final template = _buildCourseForSkill(skillTitle);
      final enrolled = template.copyWith(
        enrolledAt: DateTime.now(),
        completedPhaseIndices: const {},
        quizEarnedPoints: earnedPoints,
        quizTotalPoints: totalPoints,
        quizScore: percentage,
        quizLevel: level,
        quizCompletedAt: DateTime.now(),
        isActive: _enrolledCourses.isEmpty,
      );
      _enrolledCourses.add(enrolled);
    }

    // Sync to user profile
    final currentProfile = SettingsRepository.instance.userProfile;
    final skills = List<String>.from(currentProfile.selectedSkills);
    if (!skills.any((s) => s.toLowerCase() == skillTitle.toLowerCase())) {
      skills.add(skillTitle);
    }
    final activeRoadmap = currentProfile.activeRoadmap.isEmpty ? skillTitle : currentProfile.activeRoadmap;
    SettingsRepository.instance.updateUserProfile(
      currentProfile.copyWith(
        selectedSkills: skills,
        activeRoadmap: activeRoadmap,
      ),
    );

    enrolledCoursesNotifier.value = List.from(_enrolledCourses);
    final updatedCourse = index != -1 ? _enrolledCourses[index] : _enrolledCourses.last;
    _persistLocal();
    if (index == -1 || _pendingUploadKeys.contains(updatedCourse.title.toLowerCase().trim())) {
      _syncCourseToBackend(updatedCourse, ApiService.instance.currentUserId);
    }
    ApiService.instance.saveQuizScore(
      courseId: updatedCourse.id,
      title: skillTitle,
      category: updatedCourse.category,
      quizScore: percentage,
      quizEarnedPoints: earnedPoints,
      quizTotalPoints: totalPoints,
      quizLevel: level,
    );
    SettingsService.instance.recalculateLearningLevel();
    NotificationService.instance.notify(
      category: AppNotificationCategory.quiz,
      title: 'Quiz Completed',
      body: '$skillTitle: $percentage% ($level)',
    );
    if (percentage >= 80) {
      NotificationService.instance.notify(
        category: AppNotificationCategory.achievement,
        title: 'High Score Achievement!',
        body: 'Scored $percentage% on $skillTitle!',
      );
    }
  }

  /// Syncs enrolled courses, milestone progress, and quiz scores from MySQL
  Future<void> syncFromBackend([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    isSyncingNotifier.value = true;
    try {
      await initFromLocal(uid);
      await AssessmentRepository.instance.syncFromBackend(uid);

      // Flush pending deletes first so removed courses don't come back
      if (_pendingDeleteTitles.isNotEmpty) {
        for (final title in List<String>.from(_pendingDeleteTitles)) {
          final ok = await ApiService.instance.unenrollCourse(
            courseId: title,
            title: title,
            userId: uid,
          );
          if (ok) _pendingDeleteTitles.remove(title);
        }
        await _persistLocal(uid);
      }

      // Flush pending course resets
      if (_pendingResetKeys.isNotEmpty) {
        for (final rKey in List<String>.from(_pendingResetKeys)) {
          final course = _enrolledCourses.cast<EnrolledCourse?>().firstWhere(
                (c) => c?.title.toLowerCase().trim() == rKey,
                orElse: () => null,
              );
          final targetTitle = course?.title ?? rKey;
          final ok1 = await ApiService.instance.updateMilestoneProgress(
            courseId: course?.id ?? targetTitle,
            title: targetTitle,
            completedPhaseIndices: const [],
            userId: uid,
          );
          final ok2 = await ApiService.instance.clearAssessmentResults(
            title: targetTitle,
            userId: uid,
          );
          if (ok1 && ok2) _pendingResetKeys.remove(rKey);
        }
        await _persistLocal(uid);
      }

      // Flush pending phase/topic progress updates made offline
      if (_pendingProgressKeys.isNotEmpty) {
        for (final pKey in List<String>.from(_pendingProgressKeys)) {
          final course = _enrolledCourses.cast<EnrolledCourse?>().firstWhere(
                (c) => c?.title.toLowerCase().trim() == pKey,
                orElse: () => null,
              );
          if (course != null) {
            final ok = await ApiService.instance.updateMilestoneProgress(
              courseId: course.id,
              title: course.title,
              completedPhaseIndices: course.completedPhaseIndices.toList(),
              userId: uid,
            );
            if (ok) _pendingProgressKeys.remove(pKey);
          } else {
            _pendingProgressKeys.remove(pKey);
          }
        }
        await _persistLocal(uid);
      }

      // Retry any courses that were enrolled locally while offline or during cold start
      if (_pendingUploadKeys.isNotEmpty) {
        final pendingCourses = _enrolledCourses
            .where((c) => _pendingUploadKeys.contains(c.title.toLowerCase().trim()))
            .toList();
        for (final c in pendingCourses) {
          await _syncCourseToBackend(c, uid);
        }
      }

      final rows = await ApiService.instance.fetchEnrolledCourses(uid);
      if (rows == null) return;

      final localByKey = <String, EnrolledCourse>{
        for (final c in _enrolledCourses) c.title.toLowerCase().trim(): c,
      };

      if (rows.isEmpty) {
        if (_enrolledCourses.isNotEmpty) {
          for (final c in List<EnrolledCourse>.from(_enrolledCourses)) {
            await _syncCourseToBackend(c, uid);
          }
        } else if (AssessmentRepository.instance.history.isNotEmpty) {
          // Recover enrolled courses from MySQL assessment_results if roadmaps table was empty
          final seen = <String>{};
          for (final res in AssessmentRepository.instance.history) {
            final k = res.skillTitle.toLowerCase().trim();
            if (k.isEmpty || seen.contains(k)) continue;
            seen.add(k);
            final template = _buildCourseForSkill(res.skillTitle);
            final restored = template.copyWith(
              enrolledAt: res.completedAt,
              quizEarnedPoints: res.earnedPoints,
              quizTotalPoints: res.totalPoints,
              quizScore: res.percentage.round(),
              quizLevel: res.level.displayName,
              quizCompletedAt: res.completedAt,
              isActive: _enrolledCourses.isEmpty,
            );
            _enrolledCourses.add(restored);
            await _syncCourseToBackend(restored, uid);
          }
          enrolledCoursesNotifier.value = List.from(_enrolledCourses);
          await _persistLocal(uid);
          final currentActive = activeCourse;
          if (currentActive != null) {
            _syncActiveSkill(currentActive);
          }
        }
        return;
      }

      final synced = <EnrolledCourse>[];
      final seenTitles = <String>{};
      for (final row in rows) {
        final title = ((row['title'] as String?) ?? '').trim();
        final langName = ((row['skill_name'] as String?) ?? (row['languageName'] as String?) ?? 'Python').trim();
        final isBogusNumeric = RegExp(r'^\d+$').hasMatch(title);
        final isBogusSlug = title.contains('_') && title == title.toLowerCase();
        if (isBogusNumeric || isBogusSlug) {
          final badId = row['id']?.toString() ?? '';
          if (badId.isNotEmpty) {
            ApiService.instance.unenrollCourse(courseId: badId, title: title);
          }
          continue;
        }
        final dedupKey = (title.isNotEmpty ? title : langName).toLowerCase().trim();
        if (_pendingDeleteTitles.any((d) => d.toLowerCase().trim() == dedupKey)) {
          continue;
        }
        if (seenTitles.contains(dedupKey)) {
          continue;
        }
        seenTitles.add(dedupKey);
        final template = _buildCourseForSkill(title.isNotEmpty ? title : langName);
        final completedRaw = row['completedPhaseIndices'] as List? ?? const [];
        final completedSet = completedRaw.map((e) => (e as num).toInt()).toSet();
        final existingLocal = localByKey[dedupKey];
        final mergedPhases = _pendingProgressKeys.contains(dedupKey) && existingLocal != null
            ? existingLocal.completedPhaseIndices
            : completedSet;
        final remoteQuiz = AssessmentRepository.instance.getLatestResultForSkill(
              title.isNotEmpty ? title : langName,
            ) ??
            AssessmentRepository.instance.getLatestResultForSkill(langName);

        synced.add(template.copyWith(
          id: row['id']?.toString() ?? template.id,
          title: title.isNotEmpty ? title : template.title,
          languageName: langName,
          category: (row['category'] as String?) ?? template.category,
          description: (row['skill_description'] as String?)?.isNotEmpty == true
              ? row['skill_description'] as String
              : template.description,
          difficulty: (row['level'] as String?) ?? template.difficulty,
          totalEstimatedHours: (row['totalEstimatedHours'] as num?)?.toInt() ?? template.totalEstimatedHours,
          enrolledAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? template.enrolledAt,
          completedPhaseIndices: mergedPhases,
          completedTopicKeys: existingLocal?.completedTopicKeys ?? const {},
          quizScore: existingLocal?.quizScore ?? remoteQuiz?.percentage.round(),
          quizEarnedPoints: existingLocal?.quizEarnedPoints ?? remoteQuiz?.earnedPoints,
          quizTotalPoints: existingLocal?.quizTotalPoints ?? remoteQuiz?.totalPoints,
          quizLevel: existingLocal?.quizLevel ?? remoteQuiz?.level.displayName,
          quizCompletedAt: existingLocal?.quizCompletedAt ?? remoteQuiz?.completedAt,
          isActive: row['isActive'] == true || row['is_active'] == 1,
        ));
      }

      // Keep any local course still pending upload to backend
      for (final c in _enrolledCourses) {
        final k = c.title.toLowerCase().trim();
        if (_pendingUploadKeys.contains(k) && !seenTitles.contains(k)) {
          synced.add(c);
        }
      }

      _enrolledCourses
        ..clear()
        ..addAll(synced);
      enrolledCoursesNotifier.value = List.from(_enrolledCourses);
      await _persistLocal(uid);

      final currentActive = activeCourse;
      if (currentActive != null) {
        _syncActiveSkill(currentActive);
      }
    } finally {
      isSyncingNotifier.value = false;
    }
  }

  void setActiveCourse(String skillTitle) {
    String? activeId;
    for (int i = 0; i < _enrolledCourses.length; i++) {
      final matches = _enrolledCourses[i].title.toLowerCase() == skillTitle.toLowerCase() ||
                      _enrolledCourses[i].languageName.toLowerCase() == skillTitle.toLowerCase();
      _enrolledCourses[i] = _enrolledCourses[i].copyWith(isActive: matches);
      if (matches) {
        activeId = _enrolledCourses[i].id;
        _syncActiveSkill(_enrolledCourses[i]);
      }
    }
    enrolledCoursesNotifier.value = List.from(_enrolledCourses);
    _persistLocal();
    if (activeId != null) {
      final activeTitle = _enrolledCourses.firstWhere((c) => c.id == activeId).title;
      ApiService.instance.setActiveCourse(courseId: activeId, title: activeTitle);
    }
  }

  void _syncActiveSkill(EnrolledCourse course) {
    final allSkills = SkillRepository.categories.expand((c) => c.skills);
    final skill = allSkills.firstWhere(
      (s) => s.title.toLowerCase() == course.title.toLowerCase() ||
             s.title.toLowerCase().contains(course.languageName.toLowerCase()),
      orElse: () => SkillItem(
        title: course.title,
        category: course.category,
        description: course.description,
        keyCompetencies: const ['Core Principles', 'Architecture', 'Deployment'],
        careerOutlook: 'High Demand',
        averageSalary: '\$115,000 / yr',
        assessmentQuestions: const [],
      ),
    );
    ActiveRoadmapManager.setActiveSkill(skill);

    final currentProfile = SettingsRepository.instance.userProfile;
    SettingsRepository.instance.updateUserProfile(
      currentProfile.copyWith(activeRoadmap: course.title),
    );
  }

  List<EnrolledCourse> getAllAvailableRoadmaps() {
    return [
      _buildCourseForSkill('Python Developer'),
      _buildCourseForSkill('Flutter Developer'),
      _buildCourseForSkill('JavaScript Developer'),
      _buildCourseForSkill('Java Developer'),
      _buildCourseForSkill('C++ Developer'),
      _buildCourseForSkill('Frontend Developer'),
      _buildCourseForSkill('Backend Developer'),
      _buildCourseForSkill('Full Stack Developer'),
      _buildCourseForSkill('Data Scientist'),
      _buildCourseForSkill('DevOps Engineer'),
      _buildCourseForSkill('UI/UX Designer'),
      _buildCourseForSkill('Android Developer (Kotlin)'),
      _buildCourseForSkill('iOS Developer (Swift)'),
    ];
  }

  void resetCourseProgress(String skillTitle) {
    final index = _enrolledCourses.indexWhere(
      (c) => c.title.toLowerCase() == skillTitle.toLowerCase() ||
             c.languageName.toLowerCase() == skillTitle.toLowerCase(),
    );
    final uid = ApiService.instance.currentUserId;
    if (index != -1) {
      final current = _enrolledCourses[index];
      final rKey = current.title.toLowerCase().trim();
      _enrolledCourses[index] = current.copyWith(
        completedPhaseIndices: {},
        completedTopicKeys: {},
        clearQuiz: true,
      );
      enrolledCoursesNotifier.value = List.from(_enrolledCourses);
      _pendingProgressKeys.remove(rKey);
      _pendingResetKeys.add(rKey);
      _persistLocal(uid);

      Future.wait([
        ApiService.instance.updateMilestoneProgress(
          courseId: current.id,
          title: current.title,
          completedPhaseIndices: const [],
          userId: uid,
        ),
        ApiService.instance.clearAssessmentResults(
          title: current.title,
          userId: uid,
        ),
      ]).then((results) {
        if (results.every((r) => r)) {
          _pendingResetKeys.remove(rKey);
          _persistLocal(uid);
        }
      });
    }
    AssessmentRepository.instance.removeResultsForSkill(skillTitle);
  }

  void clearAllCourses() {
    _enrolledCourses.clear();
    _pendingUploadKeys.clear();
    _pendingDeleteTitles.clear();
    _pendingProgressKeys.clear();
    _pendingResetKeys.clear();
    enrolledCoursesNotifier.value = [];
    _persistLocal();
  }

  void resetInMemory() {
    _enrolledCourses.clear();
    _pendingUploadKeys.clear();
    _pendingDeleteTitles.clear();
    _pendingProgressKeys.clear();
    _pendingResetKeys.clear();
    _loadedUserId = null;
    enrolledCoursesNotifier.value = [];
  }

  void _initializeDefaultCourses() {
    // Start clean and empty. Real user actions populate the state.
    _enrolledCourses.clear();
    enrolledCoursesNotifier.value = [];
  }

  void seedSampleCoursesForTesting() {
    final python = _buildCourseForSkill('Python Developer').copyWith(
      enrolledAt: DateTime.now().subtract(const Duration(days: 14)),
      completedPhaseIndices: {0, 1, 2, 3}, // 4 of 6 milestones (67%)
      quizEarnedPoints: 17,
      quizTotalPoints: 20,
      quizScore: 85,
      quizLevel: 'Advanced',
      quizCompletedAt: DateTime.now().subtract(const Duration(days: 3)),
      isActive: false,
    );

    final flutter = _buildCourseForSkill('Flutter Developer').copyWith(
      enrolledAt: DateTime.now().subtract(const Duration(days: 7)),
      completedPhaseIndices: {0, 1}, // 2 of 6 milestones (33%)
      quizEarnedPoints: 18,
      quizTotalPoints: 20,
      quizScore: 90,
      quizLevel: 'Advanced',
      quizCompletedAt: DateTime.now().subtract(const Duration(days: 1)),
      isActive: true,
    );

    _enrolledCourses.clear();
    _enrolledCourses.addAll([flutter, python]);
    enrolledCoursesNotifier.value = List.from(_enrolledCourses);
  }

  List<String> getUnlockedResourceLanguages() {
    return _enrolledCourses
        .map((c) => c.languageName)
        .toSet()
        .toList();
  }

  List<LanguageResource> getResourcesForLanguage(String languageOrSkill) {
    final lower = languageOrSkill.toLowerCase().trim();

    if (lower.contains('python')) {
      return const [
        LanguageResource(
          title: 'Official Python Documentation & Standard Library',
          language: 'Python',
          category: 'Official Docs',
          description: 'Official Python 3 reference manual, standard library functions, and syntax specifications.',
          url: 'https://docs.python.org/3/',
          tag: 'Official',
          icon: Icons.description_rounded,
        ),
        LanguageResource(
          title: 'Real Python In-Depth Tutorials & Patterns',
          language: 'Python',
          category: 'Guides & Tutorials',
          description: 'Curated articles and practical architectural patterns from beginner basics to advanced metaprogramming.',
          url: 'https://realpython.com/',
          tag: 'Recommended',
          icon: Icons.menu_book_rounded,
        ),
        LanguageResource(
          title: 'FastAPI High-Performance API Documentation',
          language: 'Python',
          category: 'Official Docs',
          description: 'Modern, high-performance web framework for building APIs with Python 3.8+ based on standard Python type hints.',
          url: 'https://fastapi.tiangolo.com/',
          tag: 'Official',
          icon: Icons.api_rounded,
        ),
        LanguageResource(
          title: 'Python Cheat Sheet & Quick Syntax Reference',
          language: 'Python',
          category: 'Cheat Sheets',
          description: 'Compact reference card covering list comprehensions, generators, slicing, decorators, and OOP.',
          url: 'https://www.pythoncheatsheet.org/',
          tag: 'Cheat Sheet',
          icon: Icons.bookmarks_rounded,
        ),
        LanguageResource(
          title: 'Full Stack Python Architecture Guide',
          language: 'Python',
          category: 'Project Templates',
          description: 'Explains deployment, PostgreSQL connections, WSGI/ASGI servers, and production Docker setups.',
          url: 'https://www.fullstackpython.com/',
          tag: 'Recommended',
          icon: Icons.code_rounded,
        ),
      ];
    } else if (lower.contains('flutter') || lower.contains('dart')) {
      return const [
        LanguageResource(
          title: 'Flutter Official Documentation & Widget Catalog',
          language: 'Flutter',
          category: 'Official Docs',
          description: 'Official API reference, UI widgets, animations, layout guidelines, and multi-platform compilation.',
          url: 'https://docs.flutter.dev/',
          tag: 'Official',
          icon: Icons.description_rounded,
        ),
        LanguageResource(
          title: 'Dart Language Tour & Core Library Reference',
          language: 'Flutter',
          category: 'Guides & Tutorials',
          description: 'Complete tour of Dart sound null safety, async/await, streams, and collection operations.',
          url: 'https://dart.dev/guides/language/language-tour',
          tag: 'Official',
          icon: Icons.menu_book_rounded,
        ),
        LanguageResource(
          title: 'Flutter Riverpod & State Management Architecture',
          language: 'Flutter',
          category: 'Guides & Tutorials',
          description: 'Production-tested reactive caching and state management patterns for enterprise Flutter apps.',
          url: 'https://riverpod.dev/',
          tag: 'Recommended',
          icon: Icons.architecture_rounded,
        ),
        LanguageResource(
          title: 'Flutter Cookbook & Real-World Recipes',
          language: 'Flutter',
          category: 'Project Templates',
          description: 'Demonstrations for handling authentication, SQLite local storage, REST APIs, and responsive design.',
          url: 'https://docs.flutter.dev/cookbook',
          tag: 'Recommended',
          icon: Icons.code_rounded,
        ),
        LanguageResource(
          title: 'Dart & Flutter Cheat Sheet Handbook',
          language: 'Flutter',
          category: 'Cheat Sheets',
          description: 'Quick reference for Layout widgets, Slivers, Animations, and BuildContext navigation rules.',
          url: 'https://flutter.dev/docs/resources/cheatsheet',
          tag: 'Cheat Sheet',
          icon: Icons.bookmarks_rounded,
        ),
      ];
    } else if (lower.contains('javascript') || lower.contains('js') || lower.contains('web')) {
      return const [
        LanguageResource(
          title: 'MDN Web Docs (JavaScript Guide & Web APIs)',
          language: 'JavaScript',
          category: 'Official Docs',
          description: 'The definitive open-source documentation for ECMAScript, DOM manipulation, and modern Web APIs.',
          url: 'https://developer.mozilla.org/en-US/docs/Web/JavaScript',
          tag: 'Official',
          icon: Icons.description_rounded,
        ),
        LanguageResource(
          title: 'The Modern JavaScript Tutorial (javascript.info)',
          language: 'JavaScript',
          category: 'Guides & Tutorials',
          description: 'From fundamentals to advanced topics with simple, detailed explanations and practical tasks.',
          url: 'https://javascript.info/',
          tag: 'Recommended',
          icon: Icons.menu_book_rounded,
        ),
        LanguageResource(
          title: 'TypeScript Official Handbook',
          language: 'JavaScript',
          category: 'Official Docs',
          description: 'Type annotations, generics, interfaces, union types, and modern toolchain integration.',
          url: 'https://www.typescriptlang.org/docs/handbook/intro.html',
          tag: 'Official',
          icon: Icons.code_rounded,
        ),
        LanguageResource(
          title: 'Modern JS Cheat Sheet & ES6+ Patterns',
          language: 'JavaScript',
          category: 'Cheat Sheets',
          description: 'Destructuring, arrow functions, modules, Promises, async/await, and Array helpers at a glance.',
          url: 'https://github.com/mbeaudru/modern-js-cheatsheet',
          tag: 'Cheat Sheet',
          icon: Icons.bookmarks_rounded,
        ),
      ];
    } else if (lower.contains('java') && !lower.contains('script')) {
      return const [
        LanguageResource(
          title: 'Oracle Java Standard Edition Documentation',
          language: 'Java',
          category: 'Official Docs',
          description: 'Official documentation for JDK features, JVM tuning, collections, and concurrency utilities.',
          url: 'https://docs.oracle.com/en/java/',
          tag: 'Official',
          icon: Icons.description_rounded,
        ),
        LanguageResource(
          title: 'Spring Boot Official Quickstart & Guides',
          language: 'Java',
          category: 'Guides & Tutorials',
          description: 'Building production-grade stand-alone microservices, REST APIs, and JPA data layers with Spring.',
          url: 'https://spring.io/guides',
          tag: 'Recommended',
          icon: Icons.architecture_rounded,
        ),
        LanguageResource(
          title: 'Baeldung Java & Spring Reference Collection',
          language: 'Java',
          category: 'Guides & Tutorials',
          description: 'Practical, concise guides covering everything from core Java to Spring Security and Hibernate.',
          url: 'https://www.baeldung.com/',
          tag: 'Recommended',
          icon: Icons.menu_book_rounded,
        ),
        LanguageResource(
          title: 'Java Concurrency & Memory Model Cheat Sheet',
          language: 'Java',
          category: 'Cheat Sheets',
          description: 'Thread pools, volatile memory semantics, locks, and atomic variables cheat sheet.',
          url: 'https://devhints.io/java',
          tag: 'Cheat Sheet',
          icon: Icons.bookmarks_rounded,
        ),
      ];
    } else {
      return [
        LanguageResource(
          title: '$languageOrSkill Official Reference Handbook',
          language: languageOrSkill,
          category: 'Official Docs',
          description: 'Curated technical specifications, language standards, and official tooling reference.',
          url: 'https://devdocs.io/',
          tag: 'Official',
          icon: Icons.description_rounded,
        ),
        LanguageResource(
          title: '$languageOrSkill Best Practices & Architecture Patterns',
          language: languageOrSkill,
          category: 'Guides & Tutorials',
          description: 'Comprehensive roadmaps, design principles, testing strategies, and industry standards.',
          url: 'https://roadmap.sh/',
          tag: 'Recommended',
          icon: Icons.menu_book_rounded,
        ),
        LanguageResource(
          title: '$languageOrSkill Syntax & Tooling Quick Reference',
          language: languageOrSkill,
          category: 'Cheat Sheets',
          description: 'Essential command-line shortcuts, core syntax snippets, and environment configurations.',
          url: 'https://cheatsheets.zip/',
          tag: 'Cheat Sheet',
          icon: Icons.bookmarks_rounded,
        ),
      ];
    }
  }

  EnrolledCourse _buildCourseForSkill(String skillTitle) {
    final title = skillTitle.trim();
    final lower = title.toLowerCase();

    final spec = SubjectRoadmapRepository.getForSubject(title);
    if (spec != null) {
      final cleanName = title.replaceAll('Developer', '').replaceAll('Engineer', '').trim();
      final langName = lower == 'flutter developer'
          ? 'Dart & Flutter'
          : (cleanName.isNotEmpty ? cleanName : spec.title);
      return EnrolledCourse(
        id: title.replaceAll(' ', '_').toLowerCase(),
        title: title,
        languageName: langName,
        category: spec.category,
        description: spec.goal,
        difficulty: 'Beginner to Advanced',
        totalEstimatedHours: spec.estimatedHours,
        enrolledAt: DateTime.now(),
        phases: spec.phases,
      );
    }

    if (lower.contains('python')) {
      return EnrolledCourse(
        id: 'python_dev',
        title: 'Python Developer',
        languageName: 'Python',
        category: 'Software & Web Development',
        description: 'Comprehensive Python mastery from syntax and OOP to FastAPI, microservices, and databases.',
        difficulty: 'Beginner to Advanced',
        totalEstimatedHours: 65,
        enrolledAt: DateTime.now(),
        phases: const [
          RoadmapPhase(
            number: 1,
            title: 'Phase 1: Python Fundamentals & Data Types',
            description: 'Master basic syntax, variables, conditionals, loops, functions, lists, dicts, and tuples.',
            topics: ['Data Types & Mutability', 'Control Flow', 'Functions & Scope', 'List Comprehensions'],
            estimatedHours: 10,
          ),
          RoadmapPhase(
            number: 2,
            title: 'Phase 2: Object-Oriented Programming (OOP)',
            description: 'Classes, inheritance, polymorphism, encapsulation, dunder methods, and dataclasses.',
            topics: ['Classes & Objects', 'Inheritance & Mixins', 'Dunder Methods (__init__, __str__)', 'Custom Exceptions'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 3,
            title: 'Phase 3: Advanced Concepts & Concurrency',
            description: 'Decorators, generators, context managers, async/await, GIL, and threading.',
            topics: ['Decorators & Closures', 'Generators & Iterators', 'Asyncio & Coroutines', 'Threading vs Multiprocessing'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 4,
            title: 'Phase 4: Web Frameworks & REST APIs',
            description: 'Building high-performance APIs with FastAPI, Pydantic, dependency injection, and JWT auth.',
            topics: ['FastAPI Routing', 'Pydantic Schemas', 'JWT Authentication', 'Middleware & CORS'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 5,
            title: 'Phase 5: Databases & ORM Integration',
            description: 'PostgreSQL, SQLAlchemy, Alembic database migrations, and Redis caching.',
            topics: ['Relational Schemas', 'SQLAlchemy async ORM', 'Alembic Migrations', 'Redis Caching'],
            estimatedHours: 10,
          ),
          RoadmapPhase(
            number: 6,
            title: 'Phase 6: Testing, Docker & Cloud Deployment',
            description: 'PyTest suites, Docker containerization, CI/CD with GitHub Actions, and production deploy.',
            topics: ['PyTest & Fixtures', 'Docker Multi-stage Builds', 'CI/CD Pipelines', 'Cloud Hosting (AWS/GCP)'],
            estimatedHours: 12,
          ),
        ],
      );
    } else if (lower.contains('flutter') || lower.contains('dart')) {
      return EnrolledCourse(
        id: 'flutter_dev',
        title: 'Flutter Developer',
        languageName: 'Dart & Flutter',
        category: 'Mobile & Multiplatform',
        description: 'Cross-platform app development for iOS, Android, and Web using Dart and modern Flutter widgets.',
        difficulty: 'Beginner to Advanced',
        totalEstimatedHours: 70,
        enrolledAt: DateTime.now(),
        phases: const [
          RoadmapPhase(
            number: 1,
            title: 'Phase 1: Dart Language Core & Async',
            description: 'Dart syntax, sound null safety, collections, Futures, Streams, and async/await.',
            topics: ['Sound Null Safety', 'OOP in Dart', 'Futures & async/await', 'Streams & Reactive flow'],
            estimatedHours: 10,
          ),
          RoadmapPhase(
            number: 2,
            title: 'Phase 2: Flutter Widgets & Responsive UI',
            description: 'Stateless vs Stateful, Layout widgets, responsive design, themes, and Material 3.',
            topics: ['Widget Lifecycle', 'Layouts (Flex, Stack, Grid)', 'Custom Painting & Clips', 'Material 3 Theming'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 3,
            title: 'Phase 3: State Management Architecture',
            description: 'Managing scalable application state with Provider, Bloc, Riverpod, and ValueNotifiers.',
            topics: ['State Architecture', 'ValueNotifier & Listenable', 'Bloc / Cubit Patterns', 'Dependency Injection'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 4,
            title: 'Phase 4: Networking, REST APIs & Storage',
            description: 'HTTP communication, JSON serialization, SQLite/Hive local storage, and caching.',
            topics: ['HTTP & Dio Clients', 'JSON Serialization', 'Hive / SQLite Caching', 'Offline-first Sync'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 5,
            title: 'Phase 5: Animations, Native Channels & Hardware',
            description: 'Implicit/Explicit animations, platform channels for native Swift/Kotlin code.',
            topics: ['AnimationController & Tweens', 'Platform Channels', 'Camera & Location APIs', 'Push Notifications'],
            estimatedHours: 10,
          ),
          RoadmapPhase(
            number: 6,
            title: 'Phase 6: Testing, CI/CD & App Store Release',
            description: 'Unit/Widget/Integration tests, code signing, Fastlane automation, App Store & Play Store.',
            topics: ['Widget & Golden Tests', 'Fastlane Automation', 'Play Console & App Store Connect', 'Crashlytics'],
            estimatedHours: 12,
          ),
        ],
      );
    } else if (lower.contains('javascript') || lower.contains('typescript')) {
      return EnrolledCourse(
        id: 'javascript_dev',
        title: 'JavaScript Developer',
        languageName: 'JavaScript / TypeScript',
        category: 'Software & Web Development',
        description: 'Modern ES6+ JavaScript, TypeScript strict typing, browser internals, and Node.js backend.',
        difficulty: 'Beginner to Advanced',
        totalEstimatedHours: 65,
        enrolledAt: DateTime.now(),
        phases: const [
          RoadmapPhase(
            number: 1,
            title: 'Phase 1: Modern JavaScript & ES6+ Syntax',
            description: 'Variables (let/const), arrow functions, destructuring, modules, and template literals.',
            topics: ['ES6 Modules', 'Scope & Closures', 'Array Methods (map/filter/reduce)', 'Promises & Async/Await'],
            estimatedHours: 10,
          ),
          RoadmapPhase(
            number: 2,
            title: 'Phase 2: Event Loop, DOM & Web APIs',
            description: 'Browser event loop, call stack, microtask queue, DOM manipulation, and Storage APIs.',
            topics: ['Event Loop & Microtasks', 'DOM Event Delegation', 'Fetch & AbortController', 'Local/SessionStorage'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 3,
            title: 'Phase 3: TypeScript Foundations & Generics',
            description: 'Strict type safety, interfaces, union types, type guards, generics, and utility types.',
            topics: ['Interfaces vs Types', 'Generics & Constraints', 'Narrowing & Type Guards', 'tsconfig Configuration'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 4,
            title: 'Phase 4: Frontend Framework & State',
            description: 'Building reactive interfaces with React/Next.js, hooks, and scalable state stores.',
            topics: ['React Hooks Lifecycle', 'Server Components', 'State Stores (Zustand/Redux)', 'Tailwind & UI systems'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 5,
            title: 'Phase 5: Node.js, Express & Databases',
            description: 'Server-side runtime with Node.js, Express/NestJS APIs, MongoDB/PostgreSQL, and JWT.',
            topics: ['Node Event Emitter & Streams', 'Express Middleware', 'Prisma ORM & PostgreSQL', 'JWT Authentication'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 6,
            title: 'Phase 6: Testing, Bundling & Cloud Hosting',
            description: 'Unit testing with Vitest/Jest, Vite bundler optimization, Docker, and Vercel/AWS deployment.',
            topics: ['Vitest Unit Tests', 'Vite & Webpack Bundling', 'Docker Containers', 'Serverless & Edge Deploy'],
            estimatedHours: 10,
          ),
        ],
      );
    } else if (lower.contains('java') && !lower.contains('script')) {
      return EnrolledCourse(
        id: 'java_dev',
        title: 'Java Developer',
        languageName: 'Java',
        category: 'Software & Web Development',
        description: 'Enterprise backend development with Java 17/21, Spring Boot, JPA, and distributed systems.',
        difficulty: 'Intermediate to Advanced',
        totalEstimatedHours: 80,
        enrolledAt: DateTime.now(),
        phases: const [
          RoadmapPhase(
            number: 1,
            title: 'Phase 1: Java Core & Object-Oriented Principles',
            description: 'Java syntax, primitive types, classes, interfaces, abstract classes, and polymorphism.',
            topics: ['Core OOP Principles', 'Exception Handling', 'Java Memory Layout', 'String Pool & Immutability'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 2,
            title: 'Phase 2: Collections Framework & Generics',
            description: 'List, Set, Map, Queue implementations, Generics wildcards, and Java Streams API.',
            topics: ['HashMap Internal Mechanics', 'Generics & Type Erasure', 'Java Streams API', 'Optional Pattern'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 3,
            title: 'Phase 3: Concurrency & JVM Internals',
            description: 'Multithreading, synchronized blocks, ExecutorService, Virtual Threads, and JVM GC.',
            topics: ['Virtual Threads (Loom)', 'ExecutorService & Futures', 'Concurrent Collections', 'JVM Garbage Collectors'],
            estimatedHours: 16,
          ),
          RoadmapPhase(
            number: 4,
            title: 'Phase 4: Spring Boot 3 & REST APIs',
            description: 'Dependency injection, Spring MVC, REST controllers, Spring Security, and validation.',
            topics: ['IoC & Dependency Injection', 'Spring MVC Architecture', 'Spring Security 6 with JWT', 'Actuator Monitoring'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 5,
            title: 'Phase 5: Spring Data JPA & Databases',
            description: 'Hibernate ORM, entity mappings, transactions (@Transactional), caching, and PostgreSQL.',
            topics: ['Entity Relationships (@OneToMany)', 'Hibernate Lazy Loading & N+1', 'Transaction Management', 'Flyway Migrations'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 6,
            title: 'Phase 6: Microservices, Kafka & Cloud Deployment',
            description: 'Spring Cloud, Apache Kafka event streaming, Docker, Kubernetes, and AWS.',
            topics: ['Event-driven with Kafka', 'Docker & K8s Manifests', 'JUnit 5 & Mockito Tests', 'Microservice Resilience'],
            estimatedHours: 12,
          ),
        ],
      );
    } else if (lower.contains('c++')) {
      return EnrolledCourse(
        id: 'cpp_dev',
        title: 'C++ Developer',
        languageName: 'C++',
        category: 'Software & Web Development',
        description: 'Systems-level programming, memory control, STL algorithms, and modern C++20 standards.',
        difficulty: 'Intermediate to Advanced',
        totalEstimatedHours: 85,
        enrolledAt: DateTime.now(),
        phases: const [
          RoadmapPhase(
            number: 1,
            title: 'Phase 1: C++ Fundamentals & Memory Layout',
            description: 'Pointers, references, heap vs stack, dynamic memory allocation, and bitwise logic.',
            topics: ['Pointers & References', 'Stack vs Heap', 'Const Correctness', 'Header Files & Compilers'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 2,
            title: 'Phase 2: Object-Oriented C++ & RAII',
            description: 'Constructors, destructors, rule of three/five/zero, copy/move semantics, and operator overloading.',
            topics: ['RAII Resource Management', 'Move Semantics & rvalue refs', 'Rule of 5', 'Operator Overloading'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 3,
            title: 'Phase 3: Standard Template Library (STL)',
            description: 'Vectors, maps, sets, iterators, STL algorithms, lambdas, and function objects.',
            topics: ['STL Sequential & Associative', 'Custom Allocators', 'STL Algorithms & Ranges', 'Functors & Lambdas'],
            estimatedHours: 16,
          ),
          RoadmapPhase(
            number: 4,
            title: 'Phase 4: Modern C++ (C++17 / C++20)',
            description: 'Smart pointers (unique/shared/weak), constexpr, concepts, coroutines, and modules.',
            topics: ['Smart Pointers & Ownership', 'C++20 Concepts & Constraints', 'Modules & Namespaces', 'Variant & Optional'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 5,
            title: 'Phase 5: Concurrency & Systems Programming',
            description: 'std::thread, mutex, lock_guard, condition variables, atomic operations, and memory ordering.',
            topics: ['std::thread & Futures', 'Mutex & Deadlock Prevention', 'Atomic Operations', 'Socket Programming'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 6,
            title: 'Phase 6: Profiling, Optimization & Build Tools',
            description: 'CMake build systems, Valgrind memory leak detection, cache locality, and Google Test.',
            topics: ['CMake & Conan Packages', 'Valgrind & AddressSanitizer', 'Cache Locality Tuning', 'Google Test Suites'],
            estimatedHours: 13,
          ),
        ],
      );
    } else {
      final cleanName = title.replaceAll('Developer', '').replaceAll('Engineer', '').trim();
      final spec = SubjectRoadmapRepository.getForSubject(title);
      if (spec != null) {
        return EnrolledCourse(
          id: title.replaceAll(' ', '_').toLowerCase(),
          title: title,
          languageName: cleanName.isNotEmpty ? cleanName : title,
          category: spec.category,
          description: spec.goal,
          difficulty: 'Beginner to Advanced',
          totalEstimatedHours: spec.estimatedHours,
          enrolledAt: DateTime.now(),
          phases: spec.phases,
        );
      }

      // Dynamic fallback for any other skill in the catalog
      return EnrolledCourse(
        id: title.replaceAll(' ', '_').toLowerCase(),
        title: title,
        languageName: cleanName.isNotEmpty ? cleanName : title,
        category: 'Technology & Development',
        description: 'Comprehensive guided roadmap tailored for mastering $title.',
        difficulty: 'Beginner to Advanced',
        totalEstimatedHours: 60,
        enrolledAt: DateTime.now(),
        phases: [
          RoadmapPhase(
            number: 1,
            title: 'Phase 1: Core Fundamentals & Environment Setup',
            description: 'Tooling, prerequisites, environment setup, and baseline syntax or concepts.',
            topics: ['Tooling & CLI Setup', 'Core Syntax & Principles', 'Basic Workflow', 'First Guided Project'],
            estimatedHours: 10,
          ),
          RoadmapPhase(
            number: 2,
            title: 'Phase 2: Intermediate Architecture & Patterns',
            description: 'Design patterns, reusable component structures, and data handling.',
            topics: ['Design Patterns', 'Data Modeling', 'State & Flow Control', 'Error Handling'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 3,
            title: 'Phase 3: Ecosystem Tools, APIs & Frameworks',
            description: 'Industry-standard libraries, framework integration, and API communications.',
            topics: ['Ecosystem Libraries', 'API Communication', 'Data Persistence', 'Security Best Practices'],
            estimatedHours: 14,
          ),
          RoadmapPhase(
            number: 4,
            title: 'Phase 4: Advanced Problem Solving & Optimization',
            description: 'Performance optimization, security audits, and architectural scalability.',
            topics: ['Performance Profiling', 'Scalability Patterns', 'Security Hardening', 'Code Refactoring'],
            estimatedHours: 12,
          ),
          RoadmapPhase(
            number: 5,
            title: 'Phase 5: Capstone Production Project & Deployment',
            description: 'End-to-end production capstone, CI/CD pipeline, and portfolio deployment.',
            topics: ['Capstone Architecture', 'Automated Verification', 'Containerization & CI/CD', 'Production Release'],
            estimatedHours: 12,
          ),
        ],
      );
    }
  }
}
