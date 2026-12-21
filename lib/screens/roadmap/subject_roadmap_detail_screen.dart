import 'package:flutter/material.dart';
import '../../models/course_roadmap.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/quiz_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../assessment/quiz_screen.dart';
import 'quiz_pdf_viewer_screen.dart';

class SubjectRoadmapDetailScreen extends StatelessWidget {
  final EnrolledCourse course;

  const SubjectRoadmapDetailScreen({
    super.key,
    required this.course,
  });

  void _openQuizPdf(BuildContext context, EnrolledCourse current) {
    var report = QuizReportService.instance.getReportForSubject(current.title);
    if (report == null && current.quizScore != null) {
      report = QuizPdfReport(
        subjectName: current.title,
        category: current.category,
        scorePercentage: current.quizScore ?? 0,
        earnedPoints: current.quizEarnedPoints ?? 0,
        totalPoints: current.quizTotalPoints ?? 15,
        level: current.quizLevel ?? 'Beginner',
        completedAt: current.quizCompletedAt ?? DateTime.now(),
        items: const [],
      );
    }
    if (report == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizPdfViewerScreen(report: report!),
      ),
    );
  }

  void _startQuiz(BuildContext context, EnrolledCourse current) async {
    final assessment = await AssessmentService.instance.getAssessmentAsync(
      current.title,
      current.category,
      questionCount: 15,
    );
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(assessment: assessment),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText =
        isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(course.title),
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<List<EnrolledCourse>>(
            valueListenable:
                CourseTrackingService.instance.enrolledCoursesNotifier,
            builder: (context, courses, _) {
              final current = courses.firstWhere(
                (c) => c.id == course.id || c.title == course.title,
                orElse: () => course,
              );
              final hasQuizCompleted = current.quizScore != null ||
                  QuizReportService.instance.getReportForSubject(current.title) !=
                      null;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Subject Summary Card + Quiz PDF Option
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderCol),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.category.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            current.title,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Roadmap Progress: ${current.progressPercentage}% (${current.completedPhasesCount}/${current.phases.length} milestones)',
                            style: TextStyle(
                              fontSize: 13,
                              color: secondaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: current.progressPercentage / 100.0,
                              minHeight: 6,
                              backgroundColor: isDark
                                  ? AppTheme.inputFillDark
                                  : AppTheme.inputFill,
                              valueColor: AlwaysStoppedAnimation<Color>(primaryText),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (hasQuizCompleted)
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton.icon(
                                onPressed: () => _openQuizPdf(context, current),
                                icon: const Icon(
                                  Icons.picture_as_pdf_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  'View Quiz PDF (${current.quizScore ?? QuizReportService.instance.getReportForSubject(current.title)?.scorePercentage ?? 0}%)',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: OutlinedButton.icon(
                                onPressed: () => _startQuiz(context, current),
                                icon: Icon(
                                  Icons.quiz_outlined,
                                  size: 18,
                                  color: primaryText,
                                ),
                                label: Text(
                                  'Take Quiz to Generate PDF',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    Text(
                      'Roadmap Milestones',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),

                    ...List.generate(current.phases.length, (idx) {
                      final phase = current.phases[idx];
                      final done =
                          current.completedPhaseIndices.contains(idx);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderCol),
                        ),
                        child: CheckboxListTile(
                          value: done,
                          onChanged: (_) => CourseTrackingService.instance
                              .togglePhaseCompletion(current.title, idx),
                          title: Text(
                            'Phase ${idx + 1}: ${phase.title}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            phase.topics.join(' · '),
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                          activeColor: primaryText,
                          checkColor:
                              isDark ? AppTheme.matchaBrew : Colors.white,
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      );
                    }),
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

