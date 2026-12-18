import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/skill_data.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../explore/explore_screen.dart';
import '../roadmap/language_resources_screen.dart';
import '../roadmap/roadmap_detail_screen.dart';

class MyRoadmapsScreen extends StatelessWidget {
  const MyRoadmapsScreen({super.key});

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
        title: const Text('My Roadmaps'),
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
                            Icons.alt_route_rounded,
                            size: 48,
                            color: AppTheme.matchaBrew,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'No roadmaps yet',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Start learning your first skill with a personalized assessment and roadmap.',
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
                  final levelStr = course.quizLevel ?? 'Beginner';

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
                      : 'Core Orientation';

                  final isCompleted = course.phases.isNotEmpty &&
                      course.completedPhaseIndices.length == course.phases.length;
                  final statusText = course.isActive
                      ? 'Active'
                      : (isCompleted ? 'Completed' : 'In Progress');

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: course.isActive ? AppTheme.matchaBrew : AppTheme.borderLight,
                        width: course.isActive ? 1.6 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Title and Status Badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.title,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$levelStr · Started ${_formatDate(course.enrolledAt)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: course.isActive
                                    ? AppTheme.matchaBrew.withValues(alpha: 0.12)
                                    : (isCompleted
                                        ? Colors.green.withValues(alpha: 0.12)
                                        : AppTheme.inputFill),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                statusText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: course.isActive
                                      ? AppTheme.matchaBrew
                                      : (isCompleted ? Colors.green : AppTheme.textSecondary),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Progress Row & Bar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${course.progressPercentage}% complete',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.matchaBrew,
                              ),
                            ),
                            Text(
                              '${course.completedPhaseIndices.length} / ${course.phases.length} Milestones',
                              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: course.phases.isEmpty ? 0 : course.progressPercentage / 100,
                            minHeight: 8,
                            backgroundColor: AppTheme.inputFill,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.matchaBrew),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Current Stage & Continue Topic
                        Container(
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
                                  const Icon(Icons.flag_rounded, size: 14, color: AppTheme.matchaBrew),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Current Stage: ${currentPhase?.title ?? "Complete"}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.textMuted),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Continue: $currentTopic',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Actions
                        Row(
                          children: [
                            if (!course.isActive) ...[
                              OutlinedButton(
                                onPressed: () {
                                  CourseTrackingService.instance.setActiveCourse(course.title);
                                },
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppTheme.borderLight),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text(
                                  'Set Active',
                                  style: TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => RoadmapDetailScreen(skill: skill),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                label: const Text('Open Roadmap'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.matchaBrew,
                                  foregroundColor: AppTheme.white,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => LanguageResourcesScreen(initialLanguage: course.languageName),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.menu_book_rounded, color: AppTheme.matchaBrew),
                              tooltip: 'Resources',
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
