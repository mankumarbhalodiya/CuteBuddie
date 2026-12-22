import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../main_nav_container.dart';
import 'subject_roadmap_detail_screen.dart';

class RoadmapScreen extends StatefulWidget {
  const RoadmapScreen({super.key});

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  void _openSubjectRoadmap(BuildContext context, EnrolledCourse course) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SubjectRoadmapDetailScreen(course: course),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Roadmap & Course Tracker'),
        centerTitle: true,
        elevation: 0,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<List<EnrolledCourse>>(
            valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, enrolledCourses, _) {
              // Calculate stats
              final totalEnrolled = enrolledCourses.length;
              final totalCompletedMilestones = enrolledCourses.fold<int>(
                0,
                (sum, c) => sum + c.completedPhasesCount,
              );
              final quizzesTaken = enrolledCourses.where((c) => c.quizScore != null).toList();
              final avgQuizScore = quizzesTaken.isNotEmpty
                  ? (quizzesTaken.fold<int>(0, (sum, c) => sum + (c.quizScore ?? 0)) /
                          quizzesTaken.length)
                      .round()
                  : 0;

              return Column(
                children: [
                  // Top Summary Stats Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Builder(
                      builder: (context) {
                        final theme = Theme.of(context);
                        final isDark = theme.brightness == Brightness.dark;
                        final borderCol =
                            isDark ? AppTheme.borderDark : AppTheme.borderLight;
                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderCol),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.matchaBrew.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              _buildStatItem(
                                icon: Icons.alt_route_rounded,
                                iconColor: AppTheme.matchaBrew,
                                label: 'Enrolled',
                                value: '$totalEnrolled Courses',
                              ),
                              Container(width: 1, height: 36, color: borderCol),
                              _buildStatItem(
                                icon: Icons.check_circle_outline_rounded,
                                iconColor: Colors.teal,
                                label: 'Milestones',
                                value: '$totalCompletedMilestones Done',
                              ),
                              Container(width: 1, height: 36, color: borderCol),
                              _buildStatItem(
                                icon: Icons.military_tech_rounded,
                                iconColor: AppTheme.almond,
                                label: 'Avg Quiz',
                                value: avgQuizScore > 0 ? '$avgQuizScore%' : '--',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Main Enrolled Roadmaps Content
                  Expanded(
                    child: _buildEnrolledView(enrolledCourses),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppTheme.textSecondaryDark : AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 1: ENROLLED COURSES VIEW
  // Features:
  // - When closed: STRICTLY ONE LINE: [Language Name] ... [Progress %]
  // - When clicked: EXPANDS TO SHOW TWO LINES: Full Progress & Quiz Marks
  // =========================================================================
  Widget _buildEnrolledView(List<EnrolledCourse> enrolledCourses) {
    if (enrolledCourses.isEmpty) {
      return ValueListenableBuilder<bool>(
        valueListenable: CourseTrackingService.instance.isSyncingNotifier,
        builder: (context, isSyncing, _) {
          if (isSyncing) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppTheme.matchaBrew),
                    SizedBox(height: 16),
                    Text(
                      'Syncing your roadmaps & progress...',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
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
              const SizedBox(height: 16),
              Text(
                'No Enrolled Languages Yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enroll in a language or technology roadmap to track your milestone progress and diagnostic quiz marks.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const MainNavContainer(initialIndex: 1),
                    ),
                    (route) => false,
                  );
                },
                icon: const Icon(Icons.explore_rounded, size: 18),
                label: const Text('Explore Skills Catalog'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.matchaBrew,
                  foregroundColor: AppTheme.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
        },
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      itemCount: enrolledCourses.length,
      itemBuilder: (context, index) {
        final course = enrolledCourses[index];

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: course.isActive
                  ? AppTheme.matchaBrew
                  : (isDark ? AppTheme.borderDark : AppTheme.borderLight),
              width: course.isActive ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.matchaBrew.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // =============================================================
              // REQUIREMENT: "if i enroll in the perticulatr lanugaues theni
              // show the langauge name and progress only in one line"
              // A single horizontal row containing ONLY language name & progress!
              // =============================================================
              InkWell(
                onTap: () => _openSubjectRoadmap(context, course),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Active indicator dot if active course
                      if (course.isActive) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.matchaBrew,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],

                      // Language Name (Strictly 1 line)
                      Expanded(
                        child: Text(
                          course.languageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Progress Bar & Percentage
                      SizedBox(
                        width: 64,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: course.topicProgressPercentage / 100.0,
                            minHeight: 6,
                            backgroundColor: AppTheme.inputFill,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppTheme.matchaBrew,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${course.topicProgressPercentage}%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.matchaBrew,
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Details button / right chevron
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Details',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.matchaBrew,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: AppTheme.matchaBrew,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            ],
          ),
        );
      },
    );
  }
}
