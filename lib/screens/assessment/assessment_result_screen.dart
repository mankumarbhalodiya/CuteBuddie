import 'package:flutter/material.dart';
import '../../models/assessment_result.dart';
import '../../services/course_tracking_service.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../main_nav_container.dart';
import '../roadmap/quiz_pdf_viewer_screen.dart';
import '../roadmap/subject_roadmap_detail_screen.dart';

class AssessmentResultScreen extends StatelessWidget {
  final AssessmentResult result;
  final bool isReviewMode;

  const AssessmentResultScreen({
    super.key,
    required this.result,
    this.isReviewMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final level = result.level;

    Color levelColor;
    switch (level) {
      case SkillLevel.beginner:
        levelColor = Colors.teal;
        break;
      case SkillLevel.intermediate:
        levelColor = Colors.indigo;
        break;
      case SkillLevel.advanced:
        levelColor = AppTheme.matchaBrew;
        break;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = Theme.of(context).cardColor;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final textMuted = isDark ? Colors.white54 : AppTheme.textMuted;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isReviewMode ? 'Assessment Details' : 'Assessment Result'),
        centerTitle: true,
        leading: isReviewMode
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.pop(context),
              )
            : IconButton(
                icon: const Icon(Icons.home_outlined),
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const MainNavContainer()),
                    (route) => false,
                  );
                },
              ),
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Score Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: borderCol),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.matchaBrew.withValues(alpha: isDark ? 0.08 : 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.matchaBrew.withValues(alpha: isDark ? 0.22 : 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          result.skillTitle.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.matchaBrew,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Circle / Percentage
                      Text(
                        '${result.percentage.toInt()}%',
                        style: TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w900,
                          color: textPrimary,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        '${result.earnedPoints} of ${result.totalPoints} weighted points earned',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Level Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: levelColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: levelColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.workspace_premium_rounded, size: 20, color: levelColor),
                            const SizedBox(width: 8),
                            Text(
                              'Level: ${level.displayName}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: levelColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        level.badgeDescription,
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Difficulty Performance Cards
                Text(
                  'Difficulty Performance',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DifficultyStatCard(
                        title: 'Easy',
                        perf: result.easyPerformance,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DifficultyStatCard(
                        title: 'Medium',
                        perf: result.mediumPerformance,
                        color: Colors.amber.shade800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DifficultyStatCard(
                        title: 'Hard',
                        perf: result.hardPerformance,
                        color: Colors.deepOrangeAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Topic Mastery Analysis
                Text(
                  'Topic Analysis',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Strong Topics
                      if (result.strongTopics.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Colors.teal, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Strong Areas (${result.strongTopics.length})',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.strongTopics.map((t) {
                            return Chip(
                              label: Text(t),
                              backgroundColor: Colors.teal.withValues(alpha: 0.1),
                              labelStyle: const TextStyle(
                                color: Colors.teal,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Moderate Topics
                      if (result.moderateTopics.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(Icons.remove_circle_rounded,
                                color: Colors.amber.shade800, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Moderate Areas (${result.moderateTopics.length})',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.moderateTopics.map((t) {
                            return Chip(
                              label: Text(t),
                              backgroundColor: Colors.amber.withValues(alpha: isDark ? 0.2 : 0.12),
                              labelStyle: TextStyle(
                                color: isDark ? Colors.amber.shade300 : Colors.amber.shade900,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Weak Topics
                      if (result.weakTopics.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: Colors.deepOrangeAccent, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Needs Improvement (${result.weakTopics.length})',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.weakTopics.map((t) {
                            return Chip(
                              label: Text(t),
                              backgroundColor: Colors.deepOrange.withValues(alpha: 0.1),
                              labelStyle: const TextStyle(
                                color: Colors.deepOrangeAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Recommended Next Steps
                Text(
                  'Recommended Next Steps',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    children: List.generate(result.recommendedNextSteps.length, (idx) {
                      final step = result.recommendedNextSteps[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.matchaBrew.withValues(alpha: 0.12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${idx + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppTheme.matchaBrew,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                step,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 28),

                // CTA Buttons
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      CourseTrackingService.instance.updateQuizResult(
                        skillTitle: result.skillTitle,
                        earnedPoints: result.earnedPoints,
                        totalPoints: result.totalPoints,
                        percentage: result.percentage.toInt(),
                        level: result.level.displayName,
                      );
                      final enrolledCourse = CourseTrackingService.instance
                          .getEnrolledCourse(result.skillTitle);

                      final nav = Navigator.of(context);
                      nav.pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const MainNavContainer(initialIndex: 2),
                        ),
                        (route) => false,
                      );
                      if (enrolledCourse != null) {
                        nav.push(
                          MaterialPageRoute(
                            builder: (_) => SubjectRoadmapDetailScreen(
                              course: enrolledCourse,
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'View Personalized Roadmap',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.alt_route_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final report = QuizReportService.instance
                              .getReportForSubject(result.skillTitle) ??
                          QuizPdfReport(
                            subjectName: result.skillTitle,
                            category: result.skillCategory,
                            scorePercentage: result.percentage.toInt(),
                            earnedPoints: result.earnedPoints,
                            totalPoints: result.totalPoints,
                            level: result.level.displayName,
                            completedAt: result.completedAt,
                            items: const [],
                          );
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => QuizPdfViewerScreen(report: report),
                        ),
                      );
                    },
                    icon: Icon(
                      Icons.picture_as_pdf_rounded,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    label: Text(
                      'View Quiz PDF',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultyStatCard extends StatelessWidget {
  final String title;
  final DifficultyPerformance perf;
  final Color color;

  const _DifficultyStatCard({
    required this.title,
    required this.perf,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${perf.percentage.toInt()}%',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${perf.correctQuestions}/${perf.totalQuestions} correct',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white54 : AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
