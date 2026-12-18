import 'package:flutter/material.dart';
import '../../models/skill_data.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../roadmap/language_resources_screen.dart';
import '../roadmap/roadmap_detail_screen.dart';
import 'assessment_result_screen.dart';
import 'basic_info_screen.dart';

class SkillInfoScreen extends StatelessWidget {
  final SkillItem skill;

  const SkillInfoScreen({
    super.key,
    required this.skill,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Skill Overview'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Skill Title Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.borderLight),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.matchaBrew.withValues(alpha: 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          skill.category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.matchaBrew,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        skill.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        skill.description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Metrics Row
                      Row(
                        children: [
                          Expanded(
                            child: _MetricBadge(
                              icon: Icons.trending_up_rounded,
                              label: 'Outlook',
                              value: skill.careerOutlook,
                              color: AppTheme.matchaBrew,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricBadge(
                              icon: Icons.payments_outlined,
                              label: 'Avg Salary',
                              value: skill.averageSalary,
                              color: AppTheme.almond,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Key Competencies
                const Text(
                  'Key Competencies & Core Skills',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: skill.keyCompetencies.map((comp) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: AppTheme.matchaBrew,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            comp,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Why Take Assessment Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.almond.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.almond.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.psychology_rounded, color: AppTheme.matchaBrew, size: 28),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personalized Skill Assessment',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Take a 20-question skill test to discover your level and receive a tailored roadmap with pinpointed next steps.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Quiz Status Check (One-time completion per language/session)
                ValueListenableBuilder(
                  valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                  builder: (context, _, child) {
                    final hasFinished = CourseTrackingService.instance.hasCompletedQuiz(skill.title);
                    final enrolled = CourseTrackingService.instance.getEnrolledCourse(skill.title);
                    final latestResult = AssessmentService.instance.getLatestResultForSkill(skill.title);

                    if (hasFinished) {
                      final score = enrolled?.quizScore ?? latestResult?.percentage.toInt() ?? 0;
                      final level = enrolled?.quizLevel ?? latestResult?.level.displayName ?? 'Assessed';

                      return Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.teal.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.teal.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded, color: Colors.teal, size: 22),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Diagnostic Assessment Finished ✓',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: Colors.teal.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'You achieved $score% ($level). Personalized roadmap & curated learning resources are unlocked for this language.',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (latestResult != null) ...[
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AssessmentResultScreen(result: latestResult),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.analytics_outlined, size: 18),
                                label: const Text('View Assessment Result'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.matchaBrew,
                                  foregroundColor: AppTheme.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                final cleanLang = enrolled?.languageName ??
                                    skill.title.replaceAll('Developer', '').replaceAll('Engineer', '').trim();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => LanguageResourcesScreen(initialLanguage: cleanLang),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.menu_book_rounded, size: 18),
                              label: Text('${skill.title} Resources'),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppTheme.matchaBrew),
                                foregroundColor: AppTheme.matchaBrew,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'To retake this assessment, reset this language under Settings → Reset Languages.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      );
                    }

                    // Not finished yet: allow starting quiz
                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BasicInfoScreen(skill: skill),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.matchaBrew,
                          foregroundColor: AppTheme.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Start Skill Assessment',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Secondary CTA: Enroll in Roadmap button & Skip Assessment
                ValueListenableBuilder(
                  valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                  builder: (context, _, child) {
                    final isEnrolled = CourseTrackingService.instance.isEnrolled(skill.title);

                    return Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              if (!isEnrolled) {
                                CourseTrackingService.instance.enroll(skill.title);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Enrolled in ${skill.title}!'),
                                    backgroundColor: AppTheme.matchaBrew,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => RoadmapDetailScreen(skill: skill),
                                  ),
                                );
                              }
                            },
                            icon: Icon(
                              isEnrolled ? Icons.check_circle_outline : Icons.bookmark_add_outlined,
                              size: 18,
                              color: AppTheme.matchaBrew,
                            ),
                            label: Text(
                              isEnrolled ? 'Enrolled ✓ (View)' : 'Enroll',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.matchaBrew,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.matchaBrew),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () {
                              ActiveRoadmapManager.setActiveSkill(skill);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RoadmapDetailScreen(skill: skill),
                                ),
                              );
                            },
                            child: const Text(
                              'Skip Assessment & View Default Roadmap',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricBadge({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
