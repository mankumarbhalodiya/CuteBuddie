import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/skill_data.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../explore/explore_screen.dart';
import '../roadmap/roadmap_detail_screen.dart';

class ContinuousLearningLanguagesScreen extends StatelessWidget {
  const ContinuousLearningLanguagesScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Continuous Learning Languages'),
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
                            color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.school_outlined,
                            size: 48,
                            color: AppTheme.matchaBrew,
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
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final course = enrolledCourses[index];
                  final skill = _getMatchingSkill(course);
                  final hasQuiz = course.quizCompletedAt != null;

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.borderDark
                            : AppTheme.borderLight,
                      ),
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
                        // Header row with language name and active badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.code_rounded, color: AppTheme.matchaBrew, size: 20),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          course.languageName,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).colorScheme.onSurface,
                                          ),
                                        ),
                                        Text(
                                          course.title,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (course.isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.matchaBrew.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'ACTIVE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.matchaBrew,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Progress Indicator
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${course.completedPhaseIndices.length} of ${course.phases.length} Milestones',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                            ),
                            Text(
                              '${course.progressPercentage}%',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.matchaBrew),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: course.phases.isEmpty ? 0 : course.progressPercentage / 100,
                            minHeight: 8,
                            backgroundColor: AppTheme.inputFill,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.matchaBrew),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Diagnostic Quiz marks badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: hasQuiz
                                ? Colors.teal.withValues(alpha: 0.08)
                                : AppTheme.inputFill,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: hasQuiz
                                  ? Colors.teal.withValues(alpha: 0.3)
                                  : AppTheme.borderLight,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                hasQuiz ? Icons.check_circle_outline_rounded : Icons.pending_outlined,
                                size: 16,
                                color: hasQuiz ? Colors.teal : AppTheme.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  hasQuiz
                                      ? 'Diagnostic Quiz: ${course.quizEarnedPoints}/${course.quizTotalPoints} (${course.quizScore}%) • Level: ${course.quizLevel}'
                                      : 'Diagnostic Quiz: Not Completed Yet',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: hasQuiz ? Colors.teal.shade800 : AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                                icon: const Icon(Icons.alt_route_rounded, size: 16),
                                label: const Text('View Roadmap'),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppTheme.matchaBrew),
                                  foregroundColor: AppTheme.matchaBrew,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _showUnenrollDialog(context, course),
                            icon: const Icon(Icons.delete_outline, size: 15, color: Colors.redAccent),
                            label: const Text(
                              'Unenroll Course',
                              style: TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.w600),
                            ),
                          ),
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

  void _showUnenrollDialog(BuildContext context, EnrolledCourse course) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unenroll from Course?'),
        content: Text(
          'Are you sure you want to unenroll from ${course.title}? Your completed milestone progress will be reset.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              CourseTrackingService.instance.unenroll(course.title);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Unenrolled from ${course.title}'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Unenroll'),
          ),
        ],
      ),
    );
  }
}
