import 'package:flutter/material.dart';
import '../../models/learning_preferences.dart';
import '../../services/local_session_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../../widgets/app_logo.dart';
import '../main_nav_container.dart';

class OnboardingPreferencesScreen extends StatefulWidget {
  final int userId;
  final String displayName;

  const OnboardingPreferencesScreen({
    super.key,
    required this.userId,
    required this.displayName,
  });

  @override
  State<OnboardingPreferencesScreen> createState() =>
      _OnboardingPreferencesScreenState();
}

class _OnboardingPreferencesScreenState
    extends State<OnboardingPreferencesScreen> {
  static const List<String> roleOptions = [
    'Student',
    'Software Developer',
    'Professor / Educator',
    'Career Switcher',
    'Hobbyist',
  ];

  static const List<String> domainOptions = [
    'Technology & Programming',
    'Computer Science',
    'Mathematics',
    'General Knowledge',
    'Science',
    'English & Communication',
    'Aptitude & Reasoning',
    'Business & Finance',
  ];

  late String _selectedRole;
  late String _selectedDomain;
  late String _selectedDailyTime;
  late String _selectedExperience;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final session = LocalSessionService.instance;
    final prefs = SettingsService.instance.learningPreferences;
    _selectedRole = roleOptions.contains(session.userRole)
        ? session.userRole
        : roleOptions.first;
    _selectedDomain = domainOptions.contains(session.interestedDomain)
        ? session.interestedDomain
        : domainOptions.first;
    _selectedDailyTime = prefs.dailyLearningTime;
    _selectedExperience = prefs.experienceLevel;
  }

  String _goalForRole(String role) {
    if (role == 'Professor / Educator') return 'Prepare curriculum & research';
    if (role == 'Student') return 'Become job-ready';
    if (role == 'Career Switcher') return 'Become job-ready';
    return 'Improve existing skills';
  }

  Future<void> _saveAndContinue() async {
    setState(() => _isSaving = true);

    final currentPrefs = SettingsService.instance.learningPreferences;
    await SettingsService.instance.saveOnboardingPreferences(
      userId: widget.userId,
      role: _selectedRole,
      domain: _selectedDomain,
      newPrefs: currentPrefs.copyWith(
        dailyLearningTime: _selectedDailyTime,
        experienceLevel: _selectedExperience,
        primaryGoal: _goalForRole(_selectedRole),
      ),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavContainer()),
    );
  }

  String get _firstName {
    final trimmed = widget.displayName.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryTextColor = theme.colorScheme.onSurface;
    final secondaryTextColor =
        isDark ? Colors.white70 : AppTheme.textSecondary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppLogo(size: 30, showText: true),
                const SizedBox(height: 18),
                Text(
                  'Welcome, $_firstName! 👋',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tell Buddy a little about yourself so we can personalize your Home recommendations.',
                  style: TextStyle(
                    fontSize: 14,
                    color: secondaryTextColor,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),

                _buildSectionCard(
                  title: '1. What are you?',
                  icon: Icons.person_outline_rounded,
                  options: roleOptions,
                  selected: _selectedRole,
                  onSelect: (val) => setState(() => _selectedRole = val),
                ),
                const SizedBox(height: 14),

                _buildSectionCard(
                  title: '2. Interested Domain',
                  icon: Icons.category_outlined,
                  options: domainOptions,
                  selected: _selectedDomain,
                  onSelect: (val) => setState(() => _selectedDomain = val),
                ),
                const SizedBox(height: 14),

                _buildSectionCard(
                  title: '3. Daily Learning Time',
                  icon: Icons.schedule_rounded,
                  options: LearningPreferences.dailyTimeOptions,
                  selected: _selectedDailyTime,
                  onSelect: (val) => setState(() => _selectedDailyTime = val),
                ),
                const SizedBox(height: 14),

                _buildSectionCard(
                  title: '4. Current Experience',
                  icon: Icons.trending_up_rounded,
                  options: LearningPreferences.experienceOptions,
                  selected: _selectedExperience,
                  onSelect: (val) => setState(() => _selectedExperience = val),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveAndContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.matchaBrew,
                      foregroundColor: AppTheme.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: AppTheme.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Personalize My Home',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final borderCol = isDark ? Colors.white12 : AppTheme.borderLight;
    final chipBg = isDark ? Colors.white10 : AppTheme.inputFill;
    final textCol = theme.colorScheme.onSurface;

    return Container(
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
          Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.matchaBrew),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: textCol,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((opt) {
              final isSelected = opt == selected;
              return ChoiceChip(
                label: Text(opt),
                selected: isSelected,
                onSelected: (_) => onSelect(opt),
                selectedColor: AppTheme.matchaBrew,
                backgroundColor: chipBg,
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppTheme.white : textCol,
                ),
                side: BorderSide(
                  color: isSelected ? AppTheme.matchaBrew : borderCol,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
