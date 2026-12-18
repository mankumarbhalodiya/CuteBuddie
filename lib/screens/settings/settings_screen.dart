import 'package:flutter/material.dart';
import '../../models/learning_preferences.dart';
import '../../services/course_tracking_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../auth/login_screen.dart';
import '../explore/explore_screen.dart';
import 'about_screen.dart';
import 'appearance_screen.dart';
import 'assessment_history_screen.dart';
import 'help_screen.dart';
import 'language_screen.dart';
import 'learning_preferences_screen.dart';
import 'my_roadmaps_screen.dart';
import 'my_skills_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_screen.dart';
import 'profile_screen.dart';
import 'report_problem_screen.dart';
import 'security_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showClearLocalDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.cleaning_services_rounded, color: Colors.orangeAccent, size: 26),
            SizedBox(width: 10),
            Text(
              'Clear local data?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: const Text(
          'This will remove locally stored Cutebuddie data from this device, including your enrolled skills, milestone progress, and diagnostic assessment attempts.\n\nBackend account data (if cloud sync is active) will remain intact.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              SettingsService.instance.clearAllLocalData();
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Local data cleared successfully'),
                  backgroundColor: AppTheme.matchaBrew,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade800,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Clear Data'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.redAccent, size: 24),
            SizedBox(width: 10),
            Text(
              'Log Out',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out?',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              SettingsService.instance.deleteLocalAccountData();
              Navigator.pop(dialogCtx);
              // Cleanly pop back to root and replace with login so back navigation cannot reopen authenticated pages
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 26),
            SizedBox(width: 10),
            Text(
              'Delete Account?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.redAccent),
            ),
          ],
        ),
        content: const Text(
          'This will permanently delete your account, profile, roadmaps, and assessment history from both this device and the MySQL server. This action cannot be undone.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await SettingsService.instance.deleteAccountEverywhere();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Account and all data permanently deleted'),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Clear Local Data'),
          ),
        ],
      ),
    );
  }

  void _showDailyTimePicker(BuildContext context) {
    final current = SettingsService.instance.learningPreferences.dailyLearningTime;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daily Learning Time',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'How much time would you like to dedicate to learning each day?',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              ...LearningPreferences.dailyTimeOptions.map((opt) {
                final isSelected = opt == current;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: isSelected ? AppTheme.matchaBrew : AppTheme.textMuted,
                  ),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppTheme.matchaBrew : AppTheme.textPrimary,
                    ),
                  ),
                  onTap: () {
                    final prefs = SettingsService.instance.learningPreferences;
                    SettingsService.instance.updateLearningPreferences(
                      prefs.copyWith(dailyLearningTime: opt),
                    );
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showGoalPicker(BuildContext context) {
    final current = SettingsService.instance.learningPreferences.primaryGoal;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Learning Goal',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'What is your primary milestone for this learning journey?',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              ...LearningPreferences.goalOptions.map((opt) {
                final isSelected = opt == current;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: isSelected ? AppTheme.matchaBrew : AppTheme.textMuted,
                  ),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppTheme.matchaBrew : AppTheme.textPrimary,
                    ),
                  ),
                  onTap: () {
                    final prefs = SettingsService.instance.learningPreferences;
                    SettingsService.instance.updateLearningPreferences(
                      prefs.copyWith(primaryGoal: opt),
                    );
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showExperiencePicker(BuildContext context) {
    final current = SettingsService.instance.learningPreferences.experienceLevel;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Experience Level',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Note: Diagnostic assessment results take priority over self-reported experience.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              ...LearningPreferences.experienceOptions.map((opt) {
                final isSelected = opt == current;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: isSelected ? AppTheme.matchaBrew : AppTheme.textMuted,
                  ),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppTheme.matchaBrew : AppTheme.textPrimary,
                    ),
                  ),
                  onTap: () {
                    final prefs = SettingsService.instance.learningPreferences;
                    SettingsService.instance.updateLearningPreferences(
                      prefs.copyWith(experienceLevel: opt),
                    );
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Settings'),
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
                // 1. TOP PROFILE CARD (REAL DATA ONLY)
                ValueListenableBuilder(
                  valueListenable: SettingsService.instance.profileNotifier,
                  builder: (context, profile, _) {
                    return ValueListenableBuilder(
                      valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                      builder: (context, enrolledCourses, child) {
                        final activeCourse = CourseTrackingService.instance.activeCourse;
                        final hasSkill = activeCourse != null || profile.activeRoadmap.isNotEmpty;
                        final skillName = activeCourse?.title ?? profile.activeRoadmap;
                        final skillLevel = activeCourse?.quizLevel ?? 'Diagnostic Pending';

                        final displayName = profile.username.trim().isNotEmpty
                            ? profile.username
                            : 'Cutebuddie Learner';
                        final email = profile.email.trim().isNotEmpty
                            ? profile.email
                            : 'No email registered';
                        final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppTheme.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.borderLight),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.matchaBrew.withValues(alpha: 0.04),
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
                                  CircleAvatar(
                                    radius: 28,
                                    backgroundColor: AppTheme.almond,
                                    child: Text(
                                      initial,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 22,
                                        color: AppTheme.eclipse,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 17,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          email,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Divider(height: 1, color: AppTheme.inputFill),
                              const SizedBox(height: 14),

                              // Real Skill & Level, or "No skill started yet"
                              if (hasSkill) ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            skillName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            skillLevel,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.matchaBrew,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const ProfileScreen()),
                                      ),
                                      child: const Text(
                                        'View Profile',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.matchaBrew,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'No skill started yet',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const ExploreScreen()),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.matchaBrew,
                                        foregroundColor: AppTheme.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: const Text('Explore Skills', style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),

                // 2. PROFILE SECTION
                _buildSectionHeader('PROFILE'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('My Profile', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Edit name, username, bio & goals', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder(
                    valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                    builder: (context, courses, _) {
                      return ListTile(
                        leading: const Icon(Icons.stars_rounded, color: AppTheme.almond),
                        title: const Text('My Skills', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(
                          courses.isNotEmpty
                              ? '${courses.length} active skills tracked'
                              : 'No skills tracked yet',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MySkillsScreen())),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.history_edu_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Assessment History', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('View diagnostic scores and past quiz attempts', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssessmentHistoryScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder(
                    valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                    builder: (context, courses, _) {
                      final active = CourseTrackingService.instance.activeCourse;
                      return ListTile(
                        leading: const Icon(Icons.alt_route_rounded, color: AppTheme.matchaBrew),
                        title: const Text('My Roadmaps', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(
                          active != null
                              ? '${active.title} (${active.progressPercentage}%)'
                              : (courses.isNotEmpty ? '${courses.length} roadmaps' : 'No roadmaps yet'),
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRoadmapsScreen())),
                      );
                    },
                  ),
                ]),
                const SizedBox(height: 24),

                // 3. LEARNING SECTION
                _buildSectionHeader('LEARNING'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.tune_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Learning Preferences', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Pacing, learning style, and primary goal', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LearningPreferencesScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder(
                    valueListenable: SettingsService.instance.preferencesNotifier,
                    builder: (context, prefs, _) {
                      return ListTile(
                        leading: const Icon(Icons.schedule_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Daily Learning Time', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(prefs.dailyLearningTime, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => _showDailyTimePicker(context),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder(
                    valueListenable: SettingsService.instance.preferencesNotifier,
                    builder: (context, prefs, _) {
                      return ListTile(
                        leading: const Icon(Icons.flag_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Learning Goal', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(prefs.primaryGoal, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => _showGoalPicker(context),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder(
                    valueListenable: SettingsService.instance.preferencesNotifier,
                    builder: (context, prefs, _) {
                      return ListTile(
                        leading: const Icon(Icons.trending_up_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Experience Level', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(prefs.experienceLevel, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => _showExperiencePicker(context),
                      );
                    },
                  ),
                ]),
                const SizedBox(height: 24),

                // 4. APP SECTION
                _buildSectionHeader('APP'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.notifications_none_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Learning reminders, practice & progress alerts', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: SettingsService.instance.themeModeNotifier,
                    builder: (context, mode, _) {
                      final modeStr = mode == ThemeMode.system
                          ? 'System Default'
                          : mode == ThemeMode.dark
                              ? 'Dark'
                              : 'Light';
                      return ListTile(
                        leading: const Icon(Icons.palette_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(modeStr, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceScreen())),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder<String>(
                    valueListenable: SettingsService.instance.languageNotifier,
                    builder: (context, lang, _) {
                      return ListTile(
                        leading: const Icon(Icons.language_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Language', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(lang, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LanguageScreen())),
                      );
                    },
                  ),
                ]),
                const SizedBox(height: 24),

                // 5. PRIVACY & SECURITY SECTION
                _buildSectionHeader('PRIVACY & SECURITY'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Privacy', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Local device data footprint & storage transparency', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.security_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Security', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Change password and manage local credentials', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.cleaning_services_rounded, color: Colors.orangeAccent),
                    title: const Text('Clear Local Data', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Remove locally stored history and roadmap progress', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showClearLocalDataDialog(context),
                  ),
                ]),
                const SizedBox(height: 24),

                // 6. SUPPORT SECTION
                _buildSectionHeader('SUPPORT'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.help_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Help & FAQ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Roadmap rules, assessment scoring & checkpoints', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpFaqScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.report_problem_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Report a Problem', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Submit bugs, question corrections or feedback', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportProblemScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('About Cutebuddie', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Version, licenses & application mission', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
                  ),
                ]),
                const SizedBox(height: 24),

                // 7. ACCOUNT SECTION
                _buildSectionHeader('ACCOUNT'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    title: const Text(
                      'Log Out',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.redAccent),
                    ),
                    subtitle: const Text('Sign out of your active Cutebuddie session', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showLogoutDialog(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    title: const Text(
                      'Delete Account',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.redAccent),
                    ),
                    subtitle: const Text('Permanently erase account and all local progress', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showDeleteAccountDialog(context),
                  ),
                ]),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppTheme.textMuted,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Material(
      color: AppTheme.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Column(children: children),
      ),
    );
  }
}
