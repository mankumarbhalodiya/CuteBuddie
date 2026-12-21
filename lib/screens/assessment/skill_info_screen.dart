import 'package:flutter/material.dart';
import '../../models/skill_data.dart';
import '../../models/subject_info_data.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../roadmap/roadmap_detail_screen.dart';
import 'quiz_screen.dart';

class SkillInfoScreen extends StatelessWidget {
  final SkillItem skill;

  const SkillInfoScreen({
    super.key,
    required this.skill,
  });

  void _showOverviewSheet(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText = isDark ? Colors.white70 : AppTheme.textSecondary;

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(skill.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    skill.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              skill.description,
              style: TextStyle(fontSize: 13, color: secondaryText, height: 1.4),
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.quiz_outlined,
              label: 'Question Bank',
              value: '35 MCQs (15 sampled per quiz)',
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.trending_up_rounded,
              label: 'Outlook',
              value: skill.careerOutlook,
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.payments_outlined,
              label: 'Avg Range',
              value: skill.averageSalary,
              primaryText: primaryText,
              secondaryText: secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startQuiz(BuildContext context) async {
    final assessment = await AssessmentService.instance.getAssessmentAsync(
      skill.title,
      skill.category,
      questionCount: 15,
    );
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizScreen(assessment: assessment),
      ),
    );
  }

  void _skipQuiz(BuildContext context) {
    CourseTrackingService.instance.enroll(skill.title);
    CourseTrackingService.instance.setActiveCourse(skill.title);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoadmapDetailScreen(
          skill: skill,
          experienceLevel: 'Beginner',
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
    final secondaryText = isDark ? Colors.white70 : AppTheme.textSecondary;
    final borderCol = isDark ? Colors.white12 : AppTheme.borderLight;
    final pillBg = isDark ? Colors.white10 : AppTheme.inputFill;
    final info = SubjectInfoRepository.getForSubject(skill.title);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: Back + Info icon
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: primaryText),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    IconButton(
                      icon: Icon(Icons.info_outline_rounded, color: primaryText),
                      onPressed: () => _showOverviewSheet(context),
                    ),
                  ],
                ),
              ),

              // Main Scrollable Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Domain tag
                      Text(
                        skill.category.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: AppTheme.matchaBrew,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Emoji + Subject Title
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            skill.emoji,
                            style: const TextStyle(fontSize: 28),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              skill.title,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // 1. Overview
                      _SubjectSectionCard(
                        title: 'OVERVIEW',
                        cardBg: cardBg,
                        borderCol: borderCol,
                        secondaryText: secondaryText,
                        child: Text(
                          info?.overview ?? skill.description,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: primaryText,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2. What You'll Learn
                      if (info != null) ...[
                        _SubjectSectionCard(
                          title: "WHAT YOU'LL LEARN",
                          cardBg: cardBg,
                          borderCol: borderCol,
                          secondaryText: secondaryText,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: info.whatYoullLearn.map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16,
                                      color: primaryText,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: primaryText,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 3. Key Concepts
                        _SubjectSectionCard(
                          title: 'KEY CONCEPTS',
                          cardBg: cardBg,
                          borderCol: borderCol,
                          secondaryText: secondaryText,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: info.keyConcepts
                                .map((c) => _MetaPill(
                                      label: c,
                                      bg: pillBg,
                                      border: borderCol,
                                      textColor: primaryText,
                                    ))
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 4. Real-World Applications
                        _SubjectSectionCard(
                          title: 'REAL-WORLD APPLICATIONS',
                          cardBg: cardBg,
                          borderCol: borderCol,
                          secondaryText: secondaryText,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: info.realWorldApplications
                                .map((app) => _MetaPill(
                                      label: app,
                                      bg: pillBg,
                                      border: borderCol,
                                      textColor: primaryText,
                                    ))
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 5. Career Opportunities
                        _SubjectSectionCard(
                          title: 'CAREER OPPORTUNITIES',
                          cardBg: cardBg,
                          borderCol: borderCol,
                          secondaryText: secondaryText,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: info.careerOpportunities.map((role) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '•  ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: primaryText,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        role,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: primaryText,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 6. Prerequisites
                        _SubjectSectionCard(
                          title: 'PREREQUISITES',
                          cardBg: cardBg,
                          borderCol: borderCol,
                          secondaryText: secondaryText,
                          child: Text(
                            info.prerequisites,
                            style: TextStyle(
                              fontSize: 13,
                              color: primaryText,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 7. Why Learn This?
                        _SubjectSectionCard(
                          title: 'WHY LEARN ${skill.title.toUpperCase()}?',
                          cardBg: cardBg,
                          borderCol: borderCol,
                          secondaryText: secondaryText,
                          child: Text(
                            info.whyLearn,
                            style: TextStyle(
                              fontSize: 13,
                              color: primaryText,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ] else ...[
                        // Fallback Roadmap Topics if subject not in map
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
                                "WHAT'S INSIDE",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                  color: secondaryText,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _InsideRow(
                                level: 'Basics',
                                topics: skill.basicsTopics,
                                dotColor: AppTheme.matchaBrew,
                                primaryText: primaryText,
                                secondaryText: secondaryText,
                              ),
                              const SizedBox(height: 10),
                              _InsideRow(
                                level: 'Core skills',
                                topics: skill.coreTopics,
                                dotColor: Colors.amber,
                                primaryText: primaryText,
                                secondaryText: secondaryText,
                              ),
                              const SizedBox(height: 10),
                              _InsideRow(
                                level: 'Advanced',
                                topics: skill.advancedTopics,
                                dotColor: Colors.deepOrangeAccent,
                                primaryText: primaryText,
                                secondaryText: secondaryText,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom CTA Bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(top: BorderSide(color: borderCol)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => _startQuiz(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.matchaBrew,
                          foregroundColor: AppTheme.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Start the quiz →',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => _skipQuiz(context),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        'New to ${skill.title}? Skip the quiz →',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.matchaBrew,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color border;
  final Color textColor;

  const _MetaPill({
    required this.label,
    required this.bg,
    required this.border,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class _InsideRow extends StatelessWidget {
  final String level;
  final String topics;
  final Color dotColor;
  final Color primaryText;
  final Color secondaryText;

  const _InsideRow({
    required this.level,
    required this.topics,
    required this.dotColor,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                level,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                topics,
                style: TextStyle(
                  fontSize: 13,
                  color: secondaryText,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubjectSectionCard extends StatelessWidget {
  final String title;
  final Color cardBg;
  final Color borderCol;
  final Color secondaryText;
  final Widget child;

  const _SubjectSectionCard({
    required this.title,
    required this.cardBg,
    required this.borderCol,
    required this.secondaryText,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 10),
            child: child,
          ),
        );
      },
      child: Container(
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
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: secondaryText,
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color primaryText;
  final Color secondaryText;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppTheme.matchaBrew),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: primaryText,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 13, color: secondaryText),
          ),
        ),
      ],
    );
  }
}
