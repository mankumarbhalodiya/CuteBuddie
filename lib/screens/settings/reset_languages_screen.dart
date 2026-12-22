import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../explore/explore_screen.dart';

class ResetLanguagesScreen extends StatelessWidget {
  const ResetLanguagesScreen({super.key});

  void _showResetDialog(BuildContext context, EnrolledCourse course) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.refresh_rounded, color: Colors.orangeAccent, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Reset ${course.languageName}?',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Text(
          'This will reset all milestone progress and diagnostic quiz marks for ${course.languageName}.\n\nYou will be able to retake the diagnostic assessment and restart this roadmap from scratch.\n\nAre you sure you want to reset?',
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              CourseTrackingService.instance.resetCourseProgress(course.title);
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${course.languageName} progress has been reset.'),
                  backgroundColor: AppTheme.matchaBrew,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade800,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Reset Language'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Reset Languages'),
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
                            Icons.check_circle_outline_rounded,
                            size: 48,
                            color: AppTheme.matchaBrew,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'No Languages to Reset',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You haven\'t enrolled in or started learning any languages yet. Once you enroll or take a quiz, you can reset your progress here.',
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

              return ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: enrolledCourses.length,
                separatorBuilder: (context, index) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final course = enrolledCourses[index];
                  final hasQuiz = course.quizCompletedAt != null;
                  final isDone = course.phases.isNotEmpty &&
                      course.completedPhaseIndices.length == course.phases.length;

                  final isDark = Theme.of(context).brightness == Brightness.dark;
                  final textPrimary = Theme.of(context).colorScheme.onSurface;
                  final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
                  final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderCol),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.matchaBrew.withValues(alpha: isDark ? 0.08 : 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.languageName,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                    ),
                                  ),
                                  Text(
                                    course.title,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDone
                                    ? Colors.green.withValues(alpha: 0.14)
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : AppTheme.inputFill),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                isDone ? 'COMPLETED ✓' : '${course.progressPercentage}% Progress',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isDone ? Colors.green : textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Milestones: ${course.completedPhaseIndices.length} of ${course.phases.length} completed'
                          '${hasQuiz ? " • Quiz: ${course.quizEarnedPoints}/${course.quizTotalPoints} (${course.quizScore}%)" : ""}',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showResetDialog(context, course),
                            icon: const Icon(Icons.refresh_rounded, size: 16, color: Colors.orangeAccent),
                            label: const Text(
                              'Reset Language Progress',
                              style: TextStyle(
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.orangeAccent),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
}
