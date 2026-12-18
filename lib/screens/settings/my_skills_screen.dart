import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/skill_data.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../assessment/assessment_result_screen.dart';
import '../explore/explore_screen.dart';
import '../roadmap/language_resources_screen.dart';
import '../roadmap/roadmap_detail_screen.dart';

class MySkillsScreen extends StatelessWidget {
  const MySkillsScreen({super.key});

  SkillItem _getMatchingSkill(EnrolledCourse course) {
    final allSkills = SkillRepository.categories.expand((c) => c.skills);
    return allSkills.firstWhere(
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
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('My Skills'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<List<EnrolledCourse>>(
            valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, enrolledCourses, _) {
              if (enrolledCourses.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppTheme.almond.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.stars_rounded,
                            size: 48,
                            color: AppTheme.almond,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'You haven\'t started learning any skills yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Explore skills and start your first personalized roadmap.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const ExploreScreen()),
                            );
                          },
                          icon: const Icon(Icons.explore_rounded, size: 18),
                          label: const Text('Explore Skills'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.matchaBrew,
                            foregroundColor: AppTheme.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: enrolledCourses.length,
                separatorBuilder: (context, index) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final course = enrolledCourses[index];
                  final skill = _getMatchingSkill(course);
                  final latestAssessment = AssessmentService.instance.getLatestResultForSkill(course.title);
                  final levelText = course.quizLevel ?? (latestAssessment?.level.displayName ?? 'Diagnostic Pending');
                  final scoreText = course.quizEarnedPoints != null
                      ? '${course.quizEarnedPoints}/${course.quizTotalPoints} (${course.quizScore}%)'
                      : (latestAssessment != null
                          ? '${latestAssessment.earnedPoints}/${latestAssessment.totalPoints} (${latestAssessment.percentage.toInt()}%)'
                          : 'Not Taken');
                  final assessedDate = latestAssessment?.completedAt ?? course.quizCompletedAt;

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderLight),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Skill Title & Category
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                course.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                levelText,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.matchaBrew,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Stats Grid: Assessment & Roadmap Progress
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Assessment Score', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                  const SizedBox(height: 2),
                                  Text(
                                    scoreText,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Roadmap Progress', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${course.progressPercentage}% (${course.completedPhaseIndices.length}/${course.phases.length})',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.matchaBrew),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (assessedDate != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Last Assessed: ${_formatDate(assessedDate)}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => RoadmapDetailScreen(skill: skill),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.alt_route_rounded, size: 15),
                                label: const Text('View Roadmap'),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppTheme.matchaBrew),
                                  foregroundColor: AppTheme.matchaBrew,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (latestAssessment != null) ...[
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AssessmentResultScreen(result: latestAssessment),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.history_edu_rounded, size: 15),
                                  label: const Text('Assessment'),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppTheme.borderLight),
                                    foregroundColor: AppTheme.textPrimary,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => LanguageResourcesScreen(initialLanguage: course.languageName),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.menu_book_rounded, size: 15),
                                label: const Text('Resources'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.matchaBrew,
                                  foregroundColor: AppTheme.white,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
