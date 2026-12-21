import 'package:flutter/material.dart';
import '../../services/course_tracking_service.dart';
import '../../services/daily_practice_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import 'daily_practice_calendar_widget.dart';
import 'daily_practice_question_screen.dart';

class DailyQuestionsHubScreen extends StatelessWidget {
  const DailyQuestionsHubScreen({super.key});

  void _openCalendarModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Practice Calendar',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(ctx).colorScheme.onSurface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const DailyPracticeCalendarWidget(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondary;
    final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Daily Questions'),
        actions: [
          IconButton(
            tooltip: 'Practice Calendar',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => _openCalendarModal(context),
          ),
        ],
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              CourseTrackingService.instance.enrolledCoursesNotifier,
              DailyPracticeService.instance,
            ]),
            builder: (context, _) {
              final dp = DailyPracticeService.instance;
              final enrolledCourses =
                  CourseTrackingService.instance.enrolledCoursesNotifier.value;
              final practices = enrolledCourses.isNotEmpty
                  ? enrolledCourses
                        .map((c) => dp.ensurePracticeForCourse(c))
                        .toList()
                  : dp.subjectPractices;
              final badges = dp.earnedBadges;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Compact Streak & Activity Summary Strip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderCol),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _HubStat(
                              label: 'Current Streak',
                              value: '${dp.currentStreak} Days',
                              primaryText: primaryText,
                              secondaryText: secondaryText,
                            ),
                          ),
                          Expanded(
                            child: _HubStat(
                              label: 'Longest Streak',
                              value: '${dp.longestStreak} Days',
                              primaryText: primaryText,
                              secondaryText: secondaryText,
                            ),
                          ),
                          Expanded(
                            child: _HubStat(
                              label: 'Active Days',
                              value: '${dp.totalActiveDays}',
                              primaryText: primaryText,
                              secondaryText: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'Enrolled Subjects',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select any subject below to start its daily question quiz.',
                      style: TextStyle(fontSize: 12.5, color: secondaryText),
                    ),
                    const SizedBox(height: 12),

                    if (practices.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderCol),
                        ),
                        child: Text(
                          'No enrolled subjects yet. Explore subjects to begin.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: secondaryText,
                          ),
                        ),
                      )
                    else
                      ...practices.map((subj) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderCol),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppTheme.inputFillDark
                                          : AppTheme.inputFill,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      size: 18,
                                      color: primaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          subj.subjectTitle,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: primaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Topic: ${subj.currentTopic}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppTheme.inputFillDark
                                          : AppTheme.inputFill,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: borderCol),
                                    ),
                                    child: Text(
                                      '${subj.attemptedCount}/${subj.totalCount}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: primaryText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0,
                                  end: subj.totalCount == 0
                                      ? 0
                                      : subj.attemptedCount / subj.totalCount,
                                ),
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                                builder: (context, val, _) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: val,
                                      minHeight: 5,
                                      backgroundColor: isDark
                                          ? AppTheme.inputFillDark
                                          : AppTheme.inputFill,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            Color(0xFF16A34A),
                                          ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              ...List.generate(subj.questions.length, (qi) {
                                final q = subj.questions[qi];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      Icon(
                                        q.attempted
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                  .radio_button_unchecked_rounded,
                                        size: 15,
                                        color: q.attempted
                                            ? const Color(0xFF16A34A)
                                            : secondaryText,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Question ${qi + 1} – ${q.difficulty}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: primaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                      horizontal: 20,
                                    ),
                                    backgroundColor: isDark
                                        ? AppTheme.matchaDarkAccent
                                        : AppTheme.matchaBrew,
                                    foregroundColor: isDark
                                        ? AppTheme.backgroundDark
                                        : Colors.white,
                                    disabledBackgroundColor: isDark
                                        ? AppTheme.inputFillDark
                                        : AppTheme.inputFill,
                                    disabledForegroundColor: isDark
                                        ? AppTheme.textSecondaryDark
                                        : AppTheme.textSecondary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed:
                                      subj.attemptedCount >= subj.totalCount
                                      ? null
                                      : () {
                                          final firstOpen = subj.questions
                                              .indexWhere(
                                                (item) => !item.attempted,
                                              );
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  DailyPracticeQuestionScreen(
                                                    subjectTitle:
                                                        subj.subjectTitle,
                                                    initialQuestionIndex:
                                                        firstOpen < 0
                                                        ? 0
                                                        : firstOpen,
                                                  ),
                                            ),
                                          );
                                        },
                                  child: Text(
                                    subj.attemptedCount >= subj.totalCount
                                        ? 'Completed Today ✓'
                                        : 'Start Quiz',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderCol),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Achievement Badges',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [7, 15, 30].map((days) {
                              final unlocked = badges.any(
                                (b) => b.milestoneDays == days,
                              );
                              return Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 260),
                                  margin: EdgeInsets.only(
                                    right: days == 30 ? 0 : 8,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: unlocked
                                        ? primaryText
                                        : (isDark
                                              ? AppTheme.inputFillDark
                                              : AppTheme.inputFill),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: borderCol),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        unlocked
                                            ? Icons.emoji_events_rounded
                                            : Icons.lock_outline_rounded,
                                        size: 20,
                                        color: unlocked
                                            ? Colors.amber
                                            : secondaryText,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$days-Day',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: unlocked
                                              ? (isDark
                                                    ? AppTheme.backgroundDark
                                                    : Colors.white)
                                              : primaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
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

class _HubStat extends StatelessWidget {
  final String label;
  final String value;
  final Color primaryText;
  final Color secondaryText;

  const _HubStat({
    required this.label,
    required this.value,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: primaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: secondaryText),
        ),
      ],
    );
  }
}
