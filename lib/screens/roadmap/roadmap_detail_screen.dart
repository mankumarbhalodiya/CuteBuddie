import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../models/skill_data.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../assessment/quiz_screen.dart';
import 'quiz_pdf_viewer_screen.dart';
import 'language_resources_screen.dart';

class RoadmapDetailScreen extends StatefulWidget {
  final SkillItem skill;
  final String experienceLevel;
  final int assessmentScore;
  final int totalQuestions;

  const RoadmapDetailScreen({
    super.key,
    required this.skill,
    this.experienceLevel = 'All Levels',
    this.assessmentScore = 0,
    this.totalQuestions = 0,
  });

  @override
  State<RoadmapDetailScreen> createState() => _RoadmapDetailScreenState();
}

class _RoadmapDetailScreenState extends State<RoadmapDetailScreen> {
  @override
  void initState() {
    super.initState();
    ActiveRoadmapManager.setActiveSkill(widget.skill);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.skill.title),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<List<EnrolledCourse>>(
            valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, enrolledCourses, _) {
              final isEnrolled = CourseTrackingService.instance.isEnrolled(widget.skill.title);
              final enrolledCourse = CourseTrackingService.instance.getEnrolledCourse(widget.skill.title);

              // Use enrolledCourse or template from available roadmaps
              final course = enrolledCourse ??
                  CourseTrackingService.instance
                      .getAllAvailableRoadmaps()
                      .firstWhere(
                        (c) => c.title.toLowerCase() == widget.skill.title.toLowerCase(),
                        orElse: () => CourseTrackingService.instance
                            .getAllAvailableRoadmaps()
                            .first,
                      );

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card with Enrollment & Overview
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.borderLight),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.matchaBrew.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.matchaBrew.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.alt_route_rounded,
                                  color: AppTheme.matchaBrew,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      course.title,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${course.languageName} • ${course.category}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isEnrolled)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Enrolled',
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

                          // Description
                          Text(
                            course.description,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // If enrolled: Display the EXACT TWO LINES (Progress & Quiz Marks)
                          if (isEnrolled) ...[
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
                                  // Line 1: Full Progress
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

                                  // Line 2: Quiz Marks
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

                            // Progress Bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: course.phases.isEmpty
                                    ? 0.0
                                    : course.completedPhasesCount / course.totalPhases,
                                minHeight: 8,
                                backgroundColor: AppTheme.inputFill,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppTheme.matchaBrew,
                                ),
                              ),
                            ),
                          ] else ...[
                            // Enroll CTA
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  CourseTrackingService.instance.enroll(course.title);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Enrolled in ${course.languageName}!'),
                                      backgroundColor: AppTheme.matchaBrew,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                                label: const Text('Enroll'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.matchaBrew,
                                  foregroundColor: AppTheme.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (isEnrolled) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => LanguageResourcesScreen(initialLanguage: course.languageName),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.menu_book_rounded, size: 16),
                                label: Text('View ${course.languageName} Resources'),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppTheme.matchaBrew),
                                  foregroundColor: AppTheme.matchaBrew,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Diagnostic Quiz / Quiz PDF Button (no retake once completed)
                    Builder(
                      builder: (context) {
                        final savedReport = QuizReportService.instance
                            .getReportForSubject(course.title);
                        final hasQuiz =
                            course.quizScore != null || savedReport != null;
                        return Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  if (hasQuiz) {
                                    final report = savedReport ??
                                        QuizPdfReport(
                                          subjectName: course.title,
                                          category: course.category,
                                          scorePercentage:
                                              course.quizScore ?? 0,
                                          earnedPoints:
                                              course.quizEarnedPoints ?? 0,
                                          totalPoints:
                                              course.quizTotalPoints ?? 15,
                                          level:
                                              course.quizLevel ?? 'Beginner',
                                          completedAt:
                                              course.quizCompletedAt ??
                                                  DateTime.now(),
                                          items: const [],
                                        );
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            QuizPdfViewerScreen(report: report),
                                      ),
                                    );
                                  } else {
                                    _startQuiz(context, course);
                                  }
                                },
                                icon: Icon(
                                  hasQuiz
                                      ? Icons.picture_as_pdf_rounded
                                      : Icons.quiz_outlined,
                                  size: 18,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                                label: Text(
                                  hasQuiz
                                      ? 'View Quiz PDF'
                                      : 'Take Diagnostic Quiz',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      Theme.of(context).colorScheme.onSurface,
                                  side: BorderSide(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Roadmap Milestones Path
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Learning Milestones',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        if (isEnrolled)
                          const Text(
                            'Tap node to complete',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: course.phases.length,
                      itemBuilder: (context, index) {
                        final phase = course.phases[index];
                        final isDone = course.completedPhaseIndices.contains(index);
                        final isCurrent = index == 0 ||
                            course.completedPhaseIndices.contains(index - 1);
                        final isLast = index == course.phases.length - 1;

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Timeline node indicator
                            Column(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    if (isEnrolled) {
                                      CourseTrackingService.instance
                                          .togglePhaseCompletion(course.title, index);
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Please enroll in this course first to track milestones!'),
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  },
                                  child: CircleAvatar(
                                    radius: 18,
                                    backgroundColor: isDone
                                        ? AppTheme.matchaBrew
                                        : isCurrent
                                            ? AppTheme.almond
                                            : AppTheme.inputFill,
                                    child: isDone
                                        ? const Icon(Icons.check, color: AppTheme.white, size: 20)
                                        : Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: isCurrent
                                                  ? AppTheme.eclipse
                                                  : AppTheme.textMuted,
                                            ),
                                          ),
                                  ),
                                ),
                                if (!isLast)
                                  Container(
                                    width: 2,
                                    height: 72,
                                    color: isDone ? AppTheme.matchaBrew : AppTheme.borderLight,
                                  ),
                              ],
                            ),
                            const SizedBox(width: 16),

                            // Phase Content Card
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: InkWell(
                                  onTap: () {
                                    if (isEnrolled) {
                                      CourseTrackingService.instance
                                          .togglePhaseCompletion(course.title, index);
                                    } else {
                                      CourseTrackingService.instance.enroll(course.title);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Enrolled in ${course.languageName} roadmap!'),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppTheme.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDone
                                            ? AppTheme.matchaBrew
                                            : isCurrent
                                                ? AppTheme.almond
                                                : AppTheme.borderLight,
                                        width: isCurrent ? 1.8 : 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.matchaBrew.withValues(alpha: 0.04),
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
                                              child: Text(
                                                phase.title,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDone
                                                      ? AppTheme.matchaBrew
                                                      : AppTheme.textPrimary,
                                                  decoration: isDone
                                                      ? TextDecoration.lineThrough
                                                      : null,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${phase.estimatedHours}h',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          phase.description,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                            height: 1.3,
                                          ),
                                        ),
                                        if (phase.topics.isNotEmpty) ...[
                                          const SizedBox(height: 8),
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
                                ),
                              ),
                            ),
                          ],
                        );
                      },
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
