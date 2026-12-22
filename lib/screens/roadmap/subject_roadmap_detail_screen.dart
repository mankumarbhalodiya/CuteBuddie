import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../services/course_tracking_service.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import 'quiz_pdf_viewer_screen.dart';

class SubjectRoadmapDetailScreen extends StatefulWidget {
  final EnrolledCourse course;
  final bool readOnly;

  const SubjectRoadmapDetailScreen({
    super.key,
    required this.course,
    this.readOnly = false,
  });

  @override
  State<SubjectRoadmapDetailScreen> createState() =>
      _SubjectRoadmapDetailScreenState();
}

class _SubjectRoadmapDetailScreenState
    extends State<SubjectRoadmapDetailScreen> {
  final Set<int> _expandedModules = {0};

  EnrolledCourse get course => widget.course;

  /// Analyzes quiz performance to classify every module into:
  /// - Major Focus (missed questions / foundational gap — prepare well)
  /// - Medium Focus (steady practice)
  /// - Strong · Less Time (answered right / strong foundation — quick review)
  ({String tag, Color color, int tier})? _analyzeModule(
    RoadmapPhase phase,
    int phaseIdx,
    int totalPhases,
    EnrolledCourse current,
    QuizPdfReport? report,
  ) {
    final score = report?.scorePercentage ?? current.quizScore;
    if (score == null) return null;

    final stopWords = {
      'module', 'phase', 'introduction', 'basics', 'fundamentals',
      'advanced', 'concepts', 'with', 'using', 'practice', 'overview',
    };
    final rawText = '${phase.title} ${phase.topics.join(' ')}'.toLowerCase();
    final keywords = rawText
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 4 && !stopWords.contains(w))
        .toSet();

    int matchedRight = 0;
    int matchedWrong = 0;
    if (report != null && report.items.isNotEmpty && keywords.isNotEmpty) {
      for (final item in report.items) {
        final qText = '${item.question} ${item.explanation}'.toLowerCase();
        final hits = keywords.any((kw) => qText.contains(kw));
        if (hits) {
          if (item.isCorrect) {
            matchedRight++;
          } else {
            matchedWrong++;
          }
        }
      }
    }

    if (matchedWrong > 0) {
      return (
        tag: 'Major Focus',
        color: Colors.deepOrangeAccent,
        tier: 0,
      );
    }
    if (matchedRight > 0 && matchedWrong == 0) {
      return (
        tag: 'Strong · Less Time',
        color: Colors.teal,
        tier: 2,
      );
    }

    // Score-tier classification so every module gets Major, Medium, or Strong
    if (score >= 80) {
      if (phaseIdx < (totalPhases * 0.4).ceil()) {
        return (tag: 'Strong · Less Time', color: Colors.teal, tier: 2);
      }
      if (phaseIdx < (totalPhases * 0.8).ceil()) {
        return (tag: 'Medium Focus', color: Colors.amber.shade700, tier: 1);
      }
      return (tag: 'Major Focus', color: Colors.deepOrangeAccent, tier: 0);
    } else if (score >= 50) {
      if (phaseIdx < (totalPhases * 0.25).ceil()) {
        return (tag: 'Strong · Less Time', color: Colors.teal, tier: 2);
      }
      if (phaseIdx < (totalPhases * 0.65).ceil()) {
        return (tag: 'Medium Focus', color: Colors.amber.shade700, tier: 1);
      }
      return (tag: 'Major Focus', color: Colors.deepOrangeAccent, tier: 0);
    } else {
      if (phaseIdx < (totalPhases * 0.6).ceil()) {
        return (tag: 'Major Focus', color: Colors.deepOrangeAccent, tier: 0);
      }
      return (tag: 'Medium Focus', color: Colors.amber.shade700, tier: 1);
    }
  }

  void _toggleModule(int idx) {
    setState(() {
      if (_expandedModules.contains(idx)) {
        _expandedModules.remove(idx);
      } else {
        _expandedModules.add(idx);
      }
    });
  }

  void _openQuizPdf(BuildContext context, EnrolledCourse current) {
    var report = QuizReportService.instance.getReportForSubject(current.title);
    if (report == null && current.quizScore != null) {
      report = QuizPdfReport(
        subjectName: current.title,
        category: current.category,
        scorePercentage: current.quizScore ?? 0,
        earnedPoints: current.quizEarnedPoints ?? 0,
        totalPoints: current.quizTotalPoints ?? 15,
        level: current.quizLevel ?? 'Beginner',
        completedAt: current.quizCompletedAt ?? DateTime.now(),
        items: const [],
      );
    }
    if (report == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizPdfViewerScreen(report: report!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText =
        isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(course.title),
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<List<EnrolledCourse>>(
            valueListenable:
                CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, courses, _) {
              final current = courses.firstWhere(
                (c) => c.id == course.id || c.title == course.title,
                orElse: () => course,
              );
              final hasQuizCompleted = current.quizScore != null ||
                  QuizReportService.instance.getReportForSubject(current.title) !=
                      null;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Subject Summary Card + Quiz PDF Option
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderCol),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.category.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            current.title,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (!widget.readOnly) ...[
                            Text(
                              'Overall Progress: ${current.topicProgressPercentage}% (${current.completedTopicsCount}/${current.totalTopicsCount} topics)',
                              style: TextStyle(
                                fontSize: 13,
                                color: secondaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: current.topicProgressPercentage / 100.0,
                                minHeight: 6,
                                backgroundColor: isDark
                                    ? AppTheme.inputFillDark
                                    : AppTheme.inputFill,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(primaryText),
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (hasQuizCompleted)
                              SizedBox(
                                width: double.infinity,
                                height: 46,
                                child: ElevatedButton.icon(
                                  onPressed: () => _openQuizPdf(context, current),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.matchaBrew,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(
                                    Icons.picture_as_pdf_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'View Quiz PDF',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ] else
                            Text(
                              'Main topics overview • Complete the quiz to unlock all sub-topics & study analysis',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (!widget.readOnly)
                      Builder(
                        builder: (context) {
                          final report = QuizReportService.instance
                              .getReportForSubject(current.title);
                          final majorMods = <String>[];
                          final mediumMods = <String>[];
                          final strongMods = <String>[];
                          for (int i = 0; i < current.phases.length; i++) {
                            final res = _analyzeModule(
                              current.phases[i],
                              i,
                              current.phases.length,
                              current,
                              report,
                            );
                            if (res == null) continue;
                            if (res.tier == 0) majorMods.add(current.phases[i].title);
                            if (res.tier == 1) mediumMods.add(current.phases[i].title);
                            if (res.tier == 2) strongMods.add(current.phases[i].title);
                          }
                          if (majorMods.isEmpty &&
                              mediumMods.isEmpty &&
                              strongMods.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 18),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderCol),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'QUIZ STUDY ANALYSIS',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                    color: secondaryText,
                                  ),
                                ),
                                if (majorMods.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.priority_high_rounded,
                                        size: 16,
                                        color: Colors.deepOrangeAccent,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Major Focus (Prepare Well): ${majorMods.join(', ')}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: primaryText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (mediumMods.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.trending_flat_rounded,
                                        size: 16,
                                        color: Colors.amber.shade700,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Medium Focus (Steady Practice): ${mediumMods.join(', ')}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: primaryText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (strongMods.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.bolt_rounded,
                                        size: 16,
                                        color: Colors.teal,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Strong (Give Less Time): ${strongMods.join(', ')}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: primaryText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),

                    Text(
                      widget.readOnly ? 'Main Topics' : 'Roadmap Milestones',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),

                    ...List.generate(current.phases.length, (idx) {
                      final phase = current.phases[idx];
                      final isExpanded = !widget.readOnly && _expandedModules.contains(idx);
                      final doneTopics = current.completedTopicsInPhase(idx);
                      final totalTopics = phase.topics.length;
                      final done = totalTopics > 0
                          ? doneTopics == totalTopics
                          : current.completedPhaseIndices.contains(idx);
                      final displayTitle = phase.title.startsWith('Phase ') ||
                              phase.title.startsWith('Module ')
                          ? phase.title
                          : 'Module ${idx + 1}: ${phase.title}';
                      final report = widget.readOnly
                          ? null
                          : QuizReportService.instance
                              .getReportForSubject(current.title);
                      final analysis = widget.readOnly
                          ? null
                          : _analyzeModule(
                              phase,
                              idx,
                              current.phases.length,
                              current,
                              report,
                            );
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: widget.readOnly
                                  ? null
                                  : () => _toggleModule(idx),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 14, 14, 12),
                                child: Row(
                                  children: [
                                    if (!widget.readOnly) ...[
                                      Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_down_rounded
                                            : Icons.keyboard_arrow_right_rounded,
                                        color: primaryText,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayTitle,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: primaryText,
                                              decoration: !widget.readOnly && done
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                          if (!widget.readOnly) ...[
                                            const SizedBox(height: 2),
                                            Row(
                                              children: [
                                                Text(
                                                  '$doneTopics/$totalTopics Completed',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: secondaryText,
                                                  ),
                                                ),
                                                if (analysis != null) ...[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: analysis.color
                                                          .withValues(
                                                              alpha: 0.14),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: Text(
                                                      analysis.tag,
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: analysis.color,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (!widget.readOnly && isExpanded && phase.topics.isNotEmpty) ...[
                              Divider(height: 1, color: borderCol),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    18, 10, 14, 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: List.generate(phase.topics.length,
                                      (tIdx) {
                                    final topicDone = current.isTopicCompleted(
                                        idx, tIdx);
                                    final stepNum = (tIdx + 1)
                                        .toString()
                                        .padLeft(2, '0');
                                    final isLast =
                                        tIdx == phase.topics.length - 1;
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: widget.readOnly
                                          ? null
                                          : () => CourseTrackingService
                                              .instance
                                              .toggleTopicCompletion(
                                                  current.title, idx, tIdx),
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          top: 6,
                                          bottom: isLast ? 4 : 8,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (!widget.readOnly) ...[
                                              Container(
                                                width: 19,
                                                height: 19,
                                                margin: const EdgeInsets.only(
                                                    top: 1),
                                                decoration: BoxDecoration(
                                                  color: topicDone
                                                      ? primaryText
                                                      : Colors.transparent,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: topicDone
                                                        ? primaryText
                                                        : secondaryText,
                                                    width: 1.8,
                                                  ),
                                                ),
                                                child: topicDone
                                                    ? Icon(
                                                        Icons.check,
                                                        size: 12,
                                                        color: isDark
                                                            ? AppTheme.matchaBrew
                                                            : Colors.white,
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 10),
                                            ],
                                            Text(
                                              stepNum,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: secondaryText,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                phase.topics[tIdx],
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: !widget.readOnly &&
                                                          topicDone
                                                      ? secondaryText
                                                      : primaryText,
                                                  height: 1.3,
                                                  decoration: !widget.readOnly &&
                                                          topicDone
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

