import 'package:flutter/material.dart';
import '../../models/learning_preferences.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class LearningPreferencesScreen extends StatefulWidget {
  const LearningPreferencesScreen({super.key});

  @override
  State<LearningPreferencesScreen> createState() => _LearningPreferencesScreenState();
}

class _LearningPreferencesScreenState extends State<LearningPreferencesScreen> {
  late String _dailyTime;
  late String _style;
  late String _goal;

  @override
  void initState() {
    super.initState();
    final current = SettingsService.instance.learningPreferences;
    _dailyTime = current.dailyLearningTime;
    _style = current.preferredStyle;
    _goal = current.primaryGoal;
  }

  void _savePreferences() {
    final updated = LearningPreferences(
      dailyLearningTime: _dailyTime,
      preferredStyle: _style,
      primaryGoal: _goal,
    );
    SettingsService.instance.updateLearningPreferences(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Learning preferences saved'),
        backgroundColor: AppTheme.matchaBrew,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Learning Preferences'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Builder(
              builder: (context) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final cardBg = Theme.of(context).cardColor;
                final textPrimary = Theme.of(context).colorScheme.onSurface;
                final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
                final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SECTION 1: Daily Learning Time
                    Text(
                      'Daily Learning Commitment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'How much time do you want to invest each day?',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0; i < LearningPreferences.dailyTimeOptions.length; i++) ...[
                              if (i > 0) Divider(height: 1, indent: 50, endIndent: 16, color: borderCol),
                              _PreferenceOptionTile(
                                title: LearningPreferences.dailyTimeOptions[i],
                                isSelected: _dailyTime == LearningPreferences.dailyTimeOptions[i],
                                onTap: () => setState(() => _dailyTime = LearningPreferences.dailyTimeOptions[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // SECTION 2: Preferred Learning Style
                    Text(
                      'Preferred Learning Style',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select the method that works best for your schedule.',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0; i < LearningPreferences.styleOptions.length; i++) ...[
                              if (i > 0) Divider(height: 1, indent: 50, endIndent: 16, color: borderCol),
                              _PreferenceOptionTile(
                                title: LearningPreferences.styleOptions[i],
                                isSelected: _style == LearningPreferences.styleOptions[i],
                                onTap: () => setState(() => _style = LearningPreferences.styleOptions[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // SECTION 3: Primary Career / Skill Goal
                    Text(
                      'Primary Focus & Goal',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0; i < LearningPreferences.goalOptions.length; i++) ...[
                              if (i > 0) Divider(height: 1, indent: 50, endIndent: 16, color: borderCol),
                              _PreferenceOptionTile(
                                title: LearningPreferences.goalOptions[i],
                                isSelected: _goal == LearningPreferences.goalOptions[i],
                                onTap: () => setState(() => _goal = LearningPreferences.goalOptions[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Save CTA
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _savePreferences,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppTheme.matchaBrew,
                        ),
                        child: const Text(
                          'Save Preferences',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceOptionTile extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _PreferenceOptionTile({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.matchaBrew : AppTheme.textMuted,
              size: 20,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
