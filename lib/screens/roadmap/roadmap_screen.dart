import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../assessment/quiz_screen.dart';
import '../main_nav_container.dart';
import 'quiz_pdf_viewer_screen.dart';
import 'subject_roadmap_detail_screen.dart';

class RoadmapScreen extends StatefulWidget {
  const RoadmapScreen({super.key});

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  // Track which enrolled courses are expanded (by course ID)
  final Set<String> _expandedCourseIds = {};

  @override
  void initState() {
    super.initState();
    // Default expand the first active enrolled course so the user immediately sees the two lines
    final enrolled = CourseTrackingService.instance.enrolledCourses;
    if (enrolled.isNotEmpty) {
      final active = CourseTrackingService.instance.activeCourse ?? enrolled.first;
      _expandedCourseIds.add(active.id);
    }
  }

  void _toggleExpanded(String courseId) {
    setState(() {
      if (_expandedCourseIds.contains(courseId)) {
        _expandedCourseIds.remove(courseId);
      } else {
        _expandedCourseIds.add(courseId);
      }
    });
  }

  void _startQuiz(BuildContext context, EnrolledCourse course) {
    final assessment = AssessmentService.instance.getAssessment(
      course.title,
      course.category,
      questionCount: 15,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(assessment: assessment),
      ),
    );
  }

  void _viewQuizResult(BuildContext context, EnrolledCourse course) {
    var report = QuizReportService.instance.getReportForSubject(course.title);
    if (report == null && course.quizScore != null) {
      report = QuizPdfReport(
        subjectName: course.title,
        category: course.category,
        scorePercentage: course.quizScore ?? 0,
        earnedPoints: course.quizEarnedPoints ?? 0,
        totalPoints: course.quizTotalPoints ?? 15,
        level: course.quizLevel ?? 'Beginner',
        completedAt: course.quizCompletedAt ?? DateTime.now(),
        items: const [],
      );
    }

    if (report != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuizPdfViewerScreen(report: report!),
        ),
      );
    } else {
      _startQuiz(context, course);
    }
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderLight),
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
                          Container(width: 1, height: 36, color: AppTheme.borderLight),
                          _buildStatItem(
                            icon: Icons.check_circle_outline_rounded,
                            iconColor: Colors.teal,
                            label: 'Milestones',
                            value: '$totalCompletedMilestones Done',
                          ),
                          Container(width: 1, height: 36, color: AppTheme.borderLight),
                          _buildStatItem(
                            icon: Icons.military_tech_rounded,
                            iconColor: AppTheme.almond,
                            label: 'Avg Quiz',
                            value: avgQuizScore > 0 ? '$avgQuizScore%' : '--',
                          ),
                        ],
                      ),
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
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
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
              const Text(
                'No Enrolled Languages Yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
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
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      itemCount: enrolledCourses.length,
      itemBuilder: (context, index) {
        final course = enrolledCourses[index];
        final isExpanded = _expandedCourseIds.contains(course.id);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: course.isActive ? AppTheme.matchaBrew : AppTheme.borderLight,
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
                onTap: () => _toggleExpanded(course.id),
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
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Progress Bar & Percentage (Strictly on the SAME single line!)
                      SizedBox(
                        width: 70,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: course.phases.isEmpty
                                ? 0.0
                                : course.completedPhasesCount / course.totalPhases,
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
                        '${course.progressPercentage}%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.matchaBrew,
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Dropdown indicator
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 250),
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // =============================================================
              // REQUIREMENT: "and afert the cilck they can see the full
              // progress and guiz marks in two line s"
              // When clicked/expanded: Display full progress and quiz marks in two lines!
              // =============================================================
              if (isExpanded) ...[
                const Divider(height: 1, thickness: 1, color: AppTheme.borderLight),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Highlighted Info Box showing the EXACT TWO LINES
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.inputFill,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // -----------------------------------------------
                            // LINE 1: FULL PROGRESS
                            // -----------------------------------------------
                            Row(
                              children: [
                                const Icon(
                                  Icons.insights_rounded,
                                  size: 16,
                                  color: AppTheme.matchaBrew,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    course.line1FullProgress,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // -----------------------------------------------
                            // LINE 2: QUIZ MARKS
                            // -----------------------------------------------
                            Row(
                              children: [
                                const Icon(
                                  Icons.military_tech_rounded,
                                  size: 16,
                                  color: AppTheme.almond,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    course.line2QuizMarks,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Quick Action Buttons (Open Subject Roadmap, Quiz PDF / Take Quiz)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SubjectRoadmapDetailScreen(course: course),
                              ),
                            );
                          },
                          icon: const Icon(Icons.alt_route_rounded, size: 16),
                          label: const Text(
                            'Open Subject Roadmap',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (context) {
                          final hasQuiz = course.quizScore != null ||
                              QuizReportService.instance
                                      .getReportForSubject(course.title) !=
                                  null;
                          return Row(
                            children: [
                              if (!hasQuiz)
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _startQuiz(context, course),
                                    icon: Icon(
                                      Icons.quiz_outlined,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                    label: Text(
                                      'Take Diagnostic Quiz',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                                      side: BorderSide(
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _viewQuizResult(context, course),
                                    icon: Icon(
                                      Icons.picture_as_pdf_rounded,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                    label: Text(
                                      'Quiz PDF',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                                      side: BorderSide(
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                          if (!course.isActive) ...[
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Set as Active Roadmap',
                              icon: const Icon(Icons.star_border_rounded, color: AppTheme.almond),
                              onPressed: () {
                                CourseTrackingService.instance.setActiveCourse(course.title);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${course.languageName} is now your active roadmap!'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Interactive Roadmap Milestones Checklist
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Roadmap Milestones',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Tap milestone to update progress',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      ...List.generate(course.phases.length, (phaseIndex) {
                        final phase = course.phases[phaseIndex];
                        final isCompleted = course.completedPhaseIndices.contains(phaseIndex);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? AppTheme.matchaBrew.withValues(alpha: 0.05)
                                : AppTheme.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isCompleted
                                  ? AppTheme.matchaBrew.withValues(alpha: 0.4)
                                  : AppTheme.borderLight,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              CourseTrackingService.instance.togglePhaseCompletion(
                                course.title,
                                phaseIndex,
                              );
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Checkbox Circle
                                Container(
                                  width: 22,
                                  height: 22,
                                  margin: const EdgeInsets.only(top: 2),
                                  decoration: BoxDecoration(
                                    color: isCompleted
                                        ? AppTheme.matchaBrew
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isCompleted
                                          ? AppTheme.matchaBrew
                                          : AppTheme.textMuted,
                                      width: 2,
                                    ),
                                  ),
                                  child: isCompleted
                                      ? const Icon(Icons.check, size: 14, color: AppTheme.white)
                                      : null,
                                ),
                                const SizedBox(width: 12),

                                // Phase Details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              phase.title,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: isCompleted
                                                    ? AppTheme.matchaBrew
                                                    : AppTheme.textPrimary,
                                                decoration: isCompleted
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.inputFill,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              '${phase.estimatedHours}h',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        phase.description,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textSecondary,
                                          height: 1.3,
                                        ),
                                      ),
                                      if (phase.topics.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 4,
                                          runSpacing: 4,
                                          children: phase.topics.map((t) {
                                            return Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.inputFill,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                t,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),

                      const SizedBox(height: 8),

                      // Unenroll Option
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            _showUnenrollDialog(context, course);
                          },
                          icon: const Icon(Icons.delete_outline, size: 14, color: AppTheme.textMuted),
                          label: const Text(
                            'Unenroll from Roadmap',
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showUnenrollDialog(BuildContext context, EnrolledCourse course) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unenroll from Roadmap?'),
        content: Text(
          'Are you sure you want to unenroll from ${course.languageName}? Your completed milestone progress will be reset.',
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
                  content: Text('Unenrolled from ${course.languageName}'),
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
