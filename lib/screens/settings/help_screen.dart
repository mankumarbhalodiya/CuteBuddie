import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  final List<Map<String, String>> _faqs = const [
    {
      'q': 'What is Cutebuddie?',
      'a': 'Cutebuddie is an intelligent skill-building and career navigation app designed to guide developers and tech creators through curated milestone roadmaps, diagnostic assessments, and structured learning paths.',
    },
    {
      'q': 'How is my skill level calculated?',
      'a': 'Your level (Beginner, Intermediate, or Advanced) is computed using weighted scoring across 20 skill questions (10 Easy @ 1pt, 6 Medium @ 2pts, 4 Hard @ 3pts = 34 total points). To reach Advanced, you must score >= 75% overall and perform strongly on both Medium and Hard challenges—you cannot become Advanced by answering easy questions alone.',
    },
    {
      'q': 'How does the assessment work?',
      'a': 'Assessments feature 20 targeted questions specific to your chosen skill. You answer one question at a time without skipping or backtracking. If the app is closed or switched away, the attempt is terminated to ensure integrity.',
    },
    {
      'q': 'How is my roadmap personalized?',
      'a': 'Your assessment identifies your specific strong topics and areas needing improvement. The roadmap then suggests prioritized milestones, foundational drills, and practical projects matching your diagnostic score.',
    },
    {
      'q': 'How can I retake an assessment?',
      'a': 'You can retake an assessment at any time directly from the Result screen or by selecting the skill again from the Explore tab. All previous attempts remain saved in your Assessment History.',
    },
    {
      'q': 'How is my progress calculated?',
      'a': 'Each roadmap consists of sequential phases and milestone nodes. Tapping a node marks it as complete, dynamically updating your progress bar and overall completion percentage.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Help & FAQ'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            itemCount: _faqs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final faq = _faqs[index];
              return Material(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      iconColor: AppTheme.matchaBrew,
                      collapsedIconColor: AppTheme.textSecondary,
                      tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      childrenPadding: const EdgeInsets.only(left: 18, right: 18, bottom: 18),
                      title: Text(
                        faq['q']!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      children: [
                        Text(
                          faq['a']!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
