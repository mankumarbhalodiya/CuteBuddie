import 'package:flutter/material.dart';
import '../../models/assessment.dart';
import '../../models/skill_data.dart';
import '../../services/assessment_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import 'quiz_screen.dart';

class AssessmentIntroScreen extends StatelessWidget {
  final SkillItem skill;
  final UserBasicInfo basicInfo;

  const AssessmentIntroScreen({
    super.key,
    required this.skill,
    required this.basicInfo,
  });

  @override
  Widget build(BuildContext context) {
    final assessment = AssessmentService.instance.getAssessment(skill.title, skill.category);

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Assessment Intro'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Brand Badge
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppTheme.matchaBrew.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.matchaBrew.withValues(alpha: 0.3), width: 2),
                    ),
                    child: const Icon(
                      Icons.quiz_rounded,
                      color: AppTheme.matchaBrew,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    '${skill.title} Assessment',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    '20 Questions • 34 Max Points • Weighted Evaluation',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Question Breakdown Card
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
                      const Text(
                        'Structure & Scoring',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _BreakdownRow(
                        title: '10 Easy Questions',
                        weight: '1 pt each (10 pts total)',
                        badgeColor: Colors.teal,
                        dotColor: Colors.teal,
                      ),
                      const Divider(height: 20, color: AppTheme.inputFill),
                      _BreakdownRow(
                        title: '6 Medium Questions',
                        weight: '2 pts each (12 pts total)',
                        badgeColor: Colors.amber.shade800,
                        dotColor: Colors.amber.shade800,
                      ),
                      const Divider(height: 20, color: AppTheme.inputFill),
                      _BreakdownRow(
                        title: '4 Hard Questions',
                        weight: '3 pts each (12 pts total)',
                        badgeColor: Colors.deepOrangeAccent,
                        dotColor: Colors.deepOrangeAccent,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Rules Card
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
                      const Row(
                        children: [
                          Icon(Icons.rule_rounded, color: AppTheme.matchaBrew, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Assessment Rules',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _RuleItem(
                        icon: Icons.check_circle_outline_rounded,
                        text: 'One question at a time. Must select an answer before continuing.',
                      ),
                      _RuleItem(
                        icon: Icons.block_rounded,
                        text: 'Cannot go back to previous questions or skip questions.',
                      ),
                      _RuleItem(
                        icon: Icons.warning_amber_rounded,
                        iconColor: Colors.redAccent,
                        text: 'Anti-Interruption: Switching apps or backgrounding terminates the attempt immediately.',
                      ),
                      _RuleItem(
                        icon: Icons.analytics_outlined,
                        text: 'Generates detailed topic mastery and personalized roadmap placement.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Begin Assessment CTA
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => QuizScreen(
                            assessment: assessment,
                            basicInfo: basicInfo,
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
                        Text(
                          'Begin Assessment',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.play_arrow_rounded, size: 22),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String title;
  final String weight;
  final Color badgeColor;
  final Color dotColor;

  const _BreakdownRow({
    required this.title,
    required this.weight,
    required this.badgeColor,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            weight,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: badgeColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _RuleItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? iconColor;

  const _RuleItem({
    required this.icon,
    required this.text,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor ?? AppTheme.matchaBrew),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
