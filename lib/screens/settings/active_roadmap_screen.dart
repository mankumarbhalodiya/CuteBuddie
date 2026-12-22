import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/skill_data.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../explore/explore_screen.dart';
import '../roadmap/roadmap_detail_screen.dart';

class ActiveRoadmapScreen extends StatelessWidget {
  const ActiveRoadmapScreen({super.key});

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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Active Roadmap'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<List<EnrolledCourse>>(
            valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, enrolledCourses, _) {
              final course = CourseTrackingService.instance.activeCourse;

              if (course == null || enrolledCourses.isEmpty) {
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
                            Icons.alt_route_rounded,
                            size: 48,
                            color: AppTheme.matchaBrew,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'You don\'t have an active roadmap yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Select a skill or complete an assessment to begin your tailored roadmap.',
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
                          label: const Text('Explore Subjects'),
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

              final skill = _getMatchingSkill(course);
              final levelStr = course.quizLevel ?? 'Diagnostic Pending';

              // Determine current stage & topic
              int currentStageIndex = 0;
              for (int i = 0; i < course.phases.length; i++) {
                if (!course.completedPhaseIndices.contains(i)) {
                  currentStageIndex = i;
                  break;
                }
              }
              final currentPhase = course.phases.isNotEmpty
                  ? course.phases[currentStageIndex]
                  : null;
              final currentTopic = currentPhase != null && currentPhase.topics.isNotEmpty
                  ? currentPhase.topics.first
                  : 'Orientation & Core Setup';

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main Active Roadmap Card
                    Builder(
                      builder: (context) {
                        final isDark = Theme.of(context).brightness == Brightness.dark;
                        final textPrimary = Theme.of(context).colorScheme.onSurface;
                        final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
                        final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;
                        final dividerCol = isDark ? Colors.white10 : AppTheme.inputFill;

                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: borderCol),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.matchaBrew.withValues(alpha: isDark ? 0.08 : 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.matchaBrew.withValues(alpha: isDark ? 0.2 : 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.stars_rounded, size: 14, color: AppTheme.matchaBrew),
                                        SizedBox(width: 4),
                                        Text(
                                          'ACTIVE ROADMAP',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.matchaBrew,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'Started ${_formatDate(course.enrolledAt)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.white54 : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                course.title,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                course.description,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Real Progress Bar
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Roadmap Progress',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textPrimary),
                                  ),
                                  Text(
                                    '${course.progressPercentage}%',
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.matchaBrew),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: course.phases.isEmpty ? 0 : course.progressPercentage / 100,
                                  minHeight: 10,
                                  backgroundColor: isDark ? Colors.white12 : AppTheme.inputFill,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.matchaBrew),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Stats Grid: Level, Current Stage, Current Topic
                              _StatRow(label: 'Skill Level', value: levelStr),
                              Divider(height: 20, color: dividerCol),
                              _StatRow(
                                label: 'Current Stage',
                                value: currentPhase?.title ?? 'Not Started',
                              ),
                              Divider(height: 20, color: dividerCol),
                              _StatRow(label: 'Current Topic', value: currentTopic),
                              Divider(height: 20, color: dividerCol),
                              _StatRow(
                                label: 'Milestones Completed',
                                value: '${course.completedPhaseIndices.length} / ${course.phases.length}',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Actions
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => RoadmapDetailScreen(skill: skill),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text('Continue Learning'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.matchaBrew,
                          foregroundColor: AppTheme.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
