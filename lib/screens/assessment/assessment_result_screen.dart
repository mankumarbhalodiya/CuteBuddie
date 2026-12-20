import 'package:flutter/material.dart';
import '../../models/assessment_result.dart';
import '../../models/skill_data.dart';
import '../../services/assessment_service.dart';
import '../../services/course_tracking_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../main_nav_container.dart';
import '../roadmap/language_resources_screen.dart';
import '../roadmap/roadmap_detail_screen.dart';
import '../roadmap/track_roadmap_detail_screen.dart';
import '../../services/skill_track_service.dart';
import 'quiz_screen.dart';

class AssessmentResultScreen extends StatelessWidget {
  final AssessmentResult result;
  final bool isReviewMode;

  const AssessmentResultScreen({
    super.key,
    required this.result,
    this.isReviewMode = false,
  });

  void _showResourcesModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final weak = result.weakTopics.isNotEmpty
            ? result.weakTopics
            : ['Core Fundamentals', 'Practical Project Building'];

        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: ListView(
                controller: scrollController,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Curated Learning Resources',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Targeted study guides to strengthen your skills in ${result.skillTitle}.',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 18),
                  ...weak.map((topic) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.inputFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_stories_rounded,
                                  size: 18, color: AppTheme.matchaBrew),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  topic,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '• Official documentation walkthroughs & API reference\n• Interactive coding practice & debugging drills\n• Practical architectural mini-project sample code',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        final cleanLang = result.skillTitle
                            .replaceAll('Developer', '')
                            .replaceAll('Engineer', '')
                            .trim();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LanguageResourcesScreen(initialLanguage: cleanLang),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text('Open Full ${result.skillTitle} Resources'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.matchaBrew,
                        foregroundColor: AppTheme.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final level = result.level;

    Color levelColor;
    switch (level) {
      case SkillLevel.beginner:
        levelColor = Colors.teal;
        break;
      case SkillLevel.intermediate:
        levelColor = Colors.indigo;
        break;
      case SkillLevel.advanced:
        levelColor = AppTheme.matchaBrew;
        break;
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(isReviewMode ? 'Assessment Details' : 'Assessment Result'),
        centerTitle: true,
        leading: isReviewMode
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.pop(context),
              )
            : IconButton(
                icon: const Icon(Icons.home_outlined),
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const MainNavContainer()),
                    (route) => false,
                  );
                },
              ),
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Score Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.borderLight),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.matchaBrew.withValues(alpha: 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          result.skillTitle.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.matchaBrew,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Circle / Percentage
                      Text(
                        '${result.percentage.toInt()}%',
                        style: const TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        '${result.earnedPoints} of ${result.totalPoints} weighted points earned',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Level Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: levelColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: levelColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.workspace_premium_rounded, size: 20, color: levelColor),
                            const SizedBox(width: 8),
                            Text(
                              'Level: ${level.displayName}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: levelColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        level.badgeDescription,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Difficulty Performance Cards
                const Text(
                  'Difficulty Performance',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DifficultyStatCard(
                        title: 'Easy',
                        perf: result.easyPerformance,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DifficultyStatCard(
                        title: 'Medium',
                        perf: result.mediumPerformance,
                        color: Colors.amber.shade800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DifficultyStatCard(
                        title: 'Hard',
                        perf: result.hardPerformance,
                        color: Colors.deepOrangeAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Topic Mastery Analysis
                const Text(
                  'Topic Analysis',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Strong Topics
                      if (result.strongTopics.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Colors.teal, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Strong Areas (${result.strongTopics.length})',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.strongTopics.map((t) {
                            return Chip(
                              label: Text(t),
                              backgroundColor: Colors.teal.withValues(alpha: 0.1),
                              labelStyle: const TextStyle(
                                color: Colors.teal,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Moderate Topics
                      if (result.moderateTopics.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(Icons.remove_circle_rounded,
                                color: Colors.amber.shade800, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Moderate Areas (${result.moderateTopics.length})',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.moderateTopics.map((t) {
                            return Chip(
                              label: Text(t),
                              backgroundColor: Colors.amber.withValues(alpha: 0.12),
                              labelStyle: TextStyle(
                                color: Colors.amber.shade900,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Weak Topics
                      if (result.weakTopics.isNotEmpty) ...[
                        Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: Colors.deepOrangeAccent, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Needs Improvement (${result.weakTopics.length})',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: result.weakTopics.map((t) {
                            return Chip(
                              label: Text(t),
                              backgroundColor: Colors.deepOrange.withValues(alpha: 0.1),
                              labelStyle: const TextStyle(
                                color: Colors.deepOrangeAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Recommended Next Steps
                const Text(
                  'Recommended Next Steps',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    children: List.generate(result.recommendedNextSteps.length, (idx) {
                      final step = result.recommendedNextSteps[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.matchaBrew.withValues(alpha: 0.12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${idx + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppTheme.matchaBrew,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                step,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 28),

                // Specialization Learning Tracks (roadmap.sh)
                _buildTrackOptionsSection(context),
                const SizedBox(height: 28),

                // CTA Buttons
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final skill = SkillRepository.categories
                          .expand((c) => c.skills)
                          .firstWhere(
                            (s) => s.title == result.skillTitle,
                            orElse: () => SkillItem(
                              title: result.skillTitle,
                              category: result.skillCategory,
                              description: 'Guided learning roadmap for ${result.skillTitle}',
                              keyCompetencies: const ['Fundamentals', 'Architecture', 'Deployment'],
                              careerOutlook: 'High Demand',
                              averageSalary: '\$110,000 / yr',
                              assessmentQuestions: const [],
                            ),
                          );

                      ActiveRoadmapManager.setActiveSkill(skill);
                      CourseTrackingService.instance.updateQuizResult(
                        skillTitle: result.skillTitle,
                        earnedPoints: result.earnedPoints,
                        totalPoints: result.totalPoints,
                        percentage: result.percentage.toInt(),
                        level: result.level.displayName,
                      );

                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RoadmapDetailScreen(
                            skill: skill,
                            experienceLevel: result.level.displayName,
                            assessmentScore: result.percentage.toInt(),
                            totalQuestions: 20,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: AppTheme.matchaBrew,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('View Personalized Roadmap',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        Icon(Icons.alt_route_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _showResourcesModal(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppTheme.matchaBrew),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('View Learning Resources',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.matchaBrew,
                            )),
                        SizedBox(width: 8),
                        Icon(Icons.library_books_rounded, size: 20, color: AppTheme.matchaBrew),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      final assessment = AssessmentService.instance
                          .getAssessment(result.skillTitle, result.skillCategory, questionCount: 15);
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => QuizScreen(
                            assessment: assessment,
                            basicInfo: result.basicInfo,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
                    label: const Text(
                      'Retake Assessment',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrackOptionsSection(BuildContext context) {
    final tracks = SkillTrackService.instance.getTracksForSkill(result.skillTitle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.alt_route_rounded, size: 20, color: AppTheme.matchaBrew),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Specialization Tracks (roadmap.sh)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '3 PATHS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.orange,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Select your preferred learning path for ${result.skillTitle}. Each track has a complete step-by-step roadmap modeled after roadmap.sh:',
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
        ),
        const SizedBox(height: 14),

        ValueListenableBuilder(
          valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
          builder: (context, _, _) {
            return Column(
              children: tracks.map((track) {
                final isEnrolled = CourseTrackingService.instance.isEnrolled(track.title);

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isEnrolled
                          ? AppTheme.matchaBrew
                          : AppTheme.borderLight,
                      width: isEnrolled ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.matchaBrew.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(track.icon, size: 22, color: AppTheme.matchaBrew),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.matchaBrew.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        track.badge.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.matchaBrew,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      track.estimatedDuration,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  track.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track.subtitle,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        track.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          height: 1.4,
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
                                    builder: (_) => TrackRoadmapDetailScreen(
                                      track: track,
                                      parentSkillTitle: result.skillTitle,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.alt_route_rounded, size: 16),
                              label: const Text('View Roadmap Tree'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.matchaBrew,
                                side: const BorderSide(color: AppTheme.matchaBrew),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (isEnrolled) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Already enrolled in ${track.title}! Check your Roadmap tab.'),
                                      backgroundColor: AppTheme.matchaBrew,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                } else {
                                  SkillTrackService.instance.enrollInTrack(
                                    track: track,
                                    parentSkillTitle: result.skillTitle,
                                    onSuccess: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Enrolled in ${track.title}! Roadmap tab updated.'),
                                          backgroundColor: AppTheme.matchaBrew,
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    },
                                  );
                                }
                              },
                              icon: Icon(
                                isEnrolled ? Icons.check_circle_rounded : Icons.bookmark_add_rounded,
                                size: 16,
                              ),
                              label: Text(isEnrolled ? 'Enrolled ✓' : 'Enroll Track'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isEnrolled ? Colors.teal : AppTheme.matchaBrew,
                                foregroundColor: AppTheme.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _DifficultyStatCard extends StatelessWidget {
  final String title;
  final DifficultyPerformance perf;
  final Color color;

  const _DifficultyStatCard({
    required this.title,
    required this.perf,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${perf.percentage.toInt()}%',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${perf.correctQuestions}/${perf.totalQuestions} correct',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
