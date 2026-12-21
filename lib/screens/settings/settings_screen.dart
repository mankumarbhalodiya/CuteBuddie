import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/learning_preferences.dart';
import '../../models/notification_settings.dart';
import '../../models/user_profile.dart';
import '../../services/api_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/local_session_service.dart';
import '../../services/notification_service.dart';
import '../../services/quiz_report_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import '../auth/login_screen.dart';
import '../explore/explore_screen.dart';
import '../home/daily_questions_hub_screen.dart';
import 'about_screen.dart';
import 'appearance_screen.dart';
import 'assessment_history_screen.dart';
import 'continuous_learning_languages_screen.dart';
import 'help_screen.dart';
import 'language_screen.dart';
import 'learning_preferences_screen.dart';
import 'my_roadmaps_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_screen.dart';
import 'profile_screen.dart';
import 'report_problem_screen.dart';
import 'security_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showInfoDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showFontSizePicker(BuildContext context) {
    final options = <(String label, double scale)>[
      ('Compact', 0.9),
      ('Standard', 1.0),
      ('Large', 1.15),
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final current = SettingsService.instance.fontScale;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Font Size',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...options.map((opt) {
                  final selected = (current - opt.$2).abs() < 0.05;
                  return ListTile(
                    title: Text(opt.$1),
                    trailing: selected
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppTheme.matchaBrew)
                        : null,
                    onTap: () {
                      SettingsService.instance.setFontScale(opt.$2);
                      Navigator.pop(ctx);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showClearCacheDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Cache?'),
        content: const Text(
          'This clears temporary local caches and updates your database cache state. Your account and enrolled roadmaps will remain intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final synced = await SettingsService.instance.clearTemporaryCache();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    synced
                        ? 'Cache cleared and database updated'
                        : 'Local cache cleared',
                  ),
                  backgroundColor: AppTheme.matchaBrew,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Clear Cache'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileAvatar(UserProfile profile, double radius, String initial) {
    final avatar = profile.avatarUrl.trim();
    if (avatar.isNotEmpty &&
        !avatar.startsWith('preset:') &&
        !avatar.startsWith('http://') &&
        !avatar.startsWith('https://')) {
      final file = File(avatar);
      if (file.existsSync()) {
        return CircleAvatar(
          radius: radius,
          backgroundColor: AppTheme.almond,
          backgroundImage: FileImage(file),
        );
      }
    }
    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppTheme.almond,
        backgroundImage: NetworkImage(avatar),
      );
    }
    IconData? presetIcon;
    switch (avatar) {
      case 'preset:code':
        presetIcon = Icons.code_rounded;
        break;
      case 'preset:rocket':
        presetIcon = Icons.rocket_launch_rounded;
        break;
      case 'preset:brain':
        presetIcon = Icons.psychology_rounded;
        break;
      case 'preset:school':
        presetIcon = Icons.school_rounded;
        break;
      case 'preset:star':
        presetIcon = Icons.auto_awesome_rounded;
        break;
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.almond,
      child: presetIcon != null
          ? Icon(presetIcon, size: radius * 0.9, color: AppTheme.eclipse)
          : Text(
              initial,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: radius * 0.8,
                color: AppTheme.eclipse,
              ),
            ),
    );
  }

  void _showChangeNameDialog(BuildContext context, UserProfile user) {
    final controller = TextEditingController(text: user.username);
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Change Full Name', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Full Name'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final newName = controller.text.trim();
              SettingsService.instance.updateUserProfile(
                user.copyWith(username: newName),
              );
              LocalSessionService.instance.saveUserSession(
                userId: ApiService.instance.currentUserId,
                username: newName,
                email: user.email,
                authToken: ApiService.instance.authToken,
              );
              Navigator.pop(dialogCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Name updated in database'),
                  backgroundColor: AppTheme.matchaBrew,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.matchaBrew),
            child: const Text('Save'),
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

                        final theme = Theme.of(context);
                        final isDark = theme.brightness == Brightness.dark;
                        final primaryText = theme.colorScheme.onSurface;
                        final secondaryText = isDark
                            ? AppTheme.textSecondaryDark
                            : AppTheme.textSecondary;

                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.borderDark
                                  : AppTheme.borderLight,
                            ),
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
                                  _buildProfileAvatar(profile, 28, initial),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 17,
                                            color: primaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          email,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Divider(
                                height: 1,
                                color: isDark
                                    ? AppTheme.borderDark
                                    : AppTheme.inputFill,
                              ),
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
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: primaryText,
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

                _buildSectionHeader('SETTINGS'),
                _buildSettingsCard([
                  _buildCategoryTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Profile & Account',
                    subtitle: 'Profile picture, name & email',
                    onTap: () => _openProfileAccount(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.tune_rounded,
                    title: 'Learning Preferences',
                    subtitle: 'Language, level, goal, time & reminders',
                    onTap: () => _openLearningPrefs(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.palette_outlined,
                    title: 'Appearance',
                    subtitle: 'Theme mode, colors, font size & language',
                    onTap: () => _openAppearance(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    subtitle: 'Daily reminders, quiz, streak & progress alerts',
                    onTap: () => _openNotifications(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.insights_rounded,
                    title: 'Learning & Progress',
                    subtitle: 'Roadmaps, subjects, modules, history & calendar',
                    onTap: () => _openLearningProgress(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.security_rounded,
                    title: 'Privacy & Security',
                    subtitle: 'Password, privacy, data export & delete account',
                    onTap: () => _openPrivacySecurity(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.settings_applications_outlined,
                    title: 'General',
                    subtitle: 'App language, cache, storage, version & updates',
                    onTap: () => _openGeneral(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    subtitle: 'Help center, FAQ, contact, report & feedback',
                    onTap: () => _openHelpSupport(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  _buildCategoryTile(
                    icon: Icons.info_outline_rounded,
                    title: 'About',
                    subtitle: 'About DevJourney, terms, privacy & licenses',
                    onTap: () => _openAbout(context),
                  ),
                ]),
                const SizedBox(height: 24),

                // 10. ACCOUNT ACTIONS
                _buildSectionHeader('ACCOUNT ACTIONS'),
                _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    title: const Text(
                      'Logout',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.redAccent),
                    ),
                    subtitle: const Text('Sign out of your active session', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showLogoutDialog(context),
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


  void _openProfileAccount(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Profile & Account',
          builder: (ctx) => ValueListenableBuilder<UserProfile>(
            valueListenable: SettingsService.instance.profileNotifier,
            builder: (context, user, _) {
              final initial =
                  user.username.isNotEmpty ? user.username[0].toUpperCase() : 'U';
              return _buildSettingsCard([
                ListTile(
                  leading: _buildProfileAvatar(user, 18, initial),
                  title: const Text('Profile Picture', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Add or change your profile picture', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                ),
                const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: AppTheme.matchaBrew),
                  title: const Text('Full Name', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(user.username, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  trailing: const Icon(Icons.edit_outlined, color: AppTheme.textMuted, size: 18),
                  onTap: () => _showChangeNameDialog(context, user),
                ),
                const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                ListTile(
                  leading: const Icon(Icons.email_outlined, color: AppTheme.matchaBrew),
                  title: const Text('Email Address', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(user.email, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  trailing: const Icon(Icons.lock_outline_rounded, color: AppTheme.textMuted, size: 18),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  void _openLearningPrefs(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Learning Preferences',
          builder: (ctx) => ValueListenableBuilder<LearningPreferences>(
                  valueListenable: SettingsService.instance.preferencesNotifier,
                  builder: (context, prefs, _) {
                    final activeCourse = CourseTrackingService.instance.activeCourse;
                    final autoLevel = SettingsService.instance.calculateLearningLevel();
                    return _buildSettingsCard([
                      ListTile(
                        leading: const Icon(Icons.code_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Preferred Programming Language', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(activeCourse?.languageName ?? 'Python', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LearningPreferencesScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.trending_up_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Learning Level (Auto)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('$autoLevel · Calculated from quiz & roadmap activity', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.auto_awesome_rounded, color: AppTheme.matchaBrew, size: 18),
                        onTap: () {
                          SettingsService.instance.recalculateLearningLevel();
                          final updatedLevel = SettingsService.instance.calculateLearningLevel();
                          _showInfoDialog(
                            context,
                            'Auto Learning Level: $updatedLevel',
                            'Your learning level is automatically calculated from your quiz scores, roadmap milestone progress, and daily practice accuracy.',
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.flag_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Daily Learning Goal', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(prefs.primaryGoal, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => _showGoalPicker(context),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.schedule_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Preferred Learning Time', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(prefs.dailyLearningTime, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => _showDailyTimePicker(context),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.alarm_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Learning Reminder', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: const Text('Real-time daily study reminders', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.menu_book_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Enrolled Subjects', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: const Text('Manage enrolled subjects & unenroll (syncs DB)', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContinuousLearningLanguagesScreen())),
                      ),
                    ]);
                  },
                ),
        ),
      ),
    );
  }

  void _openAppearance(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Appearance',
          builder: (ctx) => _buildSettingsCard([
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: SettingsService.instance.themeModeNotifier,
                    builder: (context, mode, _) {
                      final modeStr = mode == ThemeMode.dark ? 'Dark' : 'Light';
                      return ListTile(
                        leading: const Icon(Icons.palette_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Theme Mode', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('$modeStr (Light · Dark)', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceScreen())),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ValueListenableBuilder<double>(
                    valueListenable: SettingsService.instance.fontScaleNotifier,
                    builder: (context, scale, _) {
                      final label = scale < 0.95
                          ? 'Compact'
                          : (scale > 1.05 ? 'Large' : 'Standard');
                      return ListTile(
                        leading: const Icon(Icons.format_size_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Font Size', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => _showFontSizePicker(context),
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
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Notifications',
          builder: (ctx) => ValueListenableBuilder<NotificationSettings>(
                  valueListenable: SettingsService.instance.notificationsNotifier,
                  builder: (context, notif, _) {
                    return _buildSettingsCard([
                      SwitchListTile(
                        secondary: const Icon(Icons.alarm_on_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Daily Learning Reminder', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        value: notif.learningReminders,
                        activeThumbColor: AppTheme.matchaBrew,
                        onChanged: (v) {
                          SettingsService.instance.updateNotificationSettings(
                            notif.copyWith(learningReminders: v),
                          );
                          if (v) {
                            NotificationService.instance.notify(
                              category: AppNotificationCategory.learningReminder,
                              title: 'Daily Learning Reminder On',
                              body: 'Real-time study reminders are active.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      SwitchListTile(
                        secondary: const Icon(Icons.quiz_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Daily Question Reminder', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        value: notif.dailyReminder,
                        activeThumbColor: AppTheme.matchaBrew,
                        onChanged: (v) {
                          SettingsService.instance.updateNotificationSettings(
                            notif.copyWith(dailyReminder: v),
                          );
                          if (v) {
                            NotificationService.instance.notify(
                              category: AppNotificationCategory.dailyQuestion,
                              title: 'Daily Question Reminder On',
                              body: 'You will be notified for daily practice.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      SwitchListTile(
                        secondary: const Icon(Icons.assignment_turned_in_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Quiz Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        value: notif.assessmentReminders,
                        activeThumbColor: AppTheme.matchaBrew,
                        onChanged: (v) {
                          SettingsService.instance.updateNotificationSettings(
                            notif.copyWith(assessmentReminders: v),
                          );
                          if (v) {
                            NotificationService.instance.notify(
                              category: AppNotificationCategory.quiz,
                              title: 'Quiz Notifications On',
                              body: 'Real-time quiz alerts enabled.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      SwitchListTile(
                        secondary: const Icon(Icons.local_fire_department_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Learning Streak Reminder', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        value: notif.learningStreakReminders,
                        activeThumbColor: AppTheme.matchaBrew,
                        onChanged: (v) {
                          SettingsService.instance.updateNotificationSettings(
                            notif.copyWith(learningStreakReminders: v),
                          );
                          if (v) {
                            NotificationService.instance.notify(
                              category: AppNotificationCategory.streak,
                              title: 'Learning Streak Reminder On',
                              body: 'Real-time streak alerts enabled.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      SwitchListTile(
                        secondary: const Icon(Icons.alt_route_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Roadmap Progress Updates', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        value: notif.roadmapProgress,
                        activeThumbColor: AppTheme.matchaBrew,
                        onChanged: (v) {
                          SettingsService.instance.updateNotificationSettings(
                            notif.copyWith(roadmapProgress: v),
                          );
                          if (v) {
                            NotificationService.instance.notify(
                              category: AppNotificationCategory.roadmapProgress,
                              title: 'Roadmap Progress Updates On',
                              body: 'Real-time milestone updates enabled.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      SwitchListTile(
                        secondary: const Icon(Icons.emoji_events_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Achievement Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        value: notif.achievementNotifications,
                        activeThumbColor: AppTheme.matchaBrew,
                        onChanged: (v) {
                          SettingsService.instance.updateNotificationSettings(
                            notif.copyWith(achievementNotifications: v),
                          );
                          if (v) {
                            NotificationService.instance.notify(
                              category: AppNotificationCategory.achievement,
                              title: 'Achievement Notifications On',
                              body: 'Real-time achievement alerts enabled.',
                            );
                          }
                        },
                      ),
                    ]);
                  },
                ),
        ),
      ),
    );
  }

  void _openLearningProgress(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Learning & Progress',
          builder: (ctx) => ValueListenableBuilder(
                  valueListenable: CourseTrackingService.instance.enrolledCoursesNotifier,
                  builder: (context, courses, _) {
                    final completedMods = courses.fold<int>(
                      0,
                      (sum, c) => sum + c.completedPhasesCount,
                    );
                    return _buildSettingsCard([
                      ListTile(
                        leading: const Icon(Icons.map_outlined, color: AppTheme.matchaBrew),
                        title: const Text('My Learning Roadmaps', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('${courses.length} active roadmaps', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRoadmapsScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.library_books_outlined, color: AppTheme.matchaBrew),
                        title: const Text('Enrolled Subjects', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('${courses.length} enrolled subjects', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContinuousLearningLanguagesScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.check_circle_outline_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Completed Modules', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('$completedMods modules completed', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRoadmapsScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.history_edu_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Learning History', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: const Text('Diagnostic scores & past quiz attempts', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssessmentHistoryScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.today_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Daily Question History', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: const Text('Review daily question practice', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DailyQuestionsHubScreen())),
                      ),
                      const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                      ListTile(
                        leading: const Icon(Icons.calendar_month_rounded, color: AppTheme.matchaBrew),
                        title: const Text('Calendar & Activity', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: const Text('Daily practice streak & calendar', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DailyQuestionsHubScreen())),
                      ),
                    ]);
                  },
                ),
        ),
      ),
    );
  }

  void _openPrivacySecurity(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Privacy & Security',
          builder: (ctx) => _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.lock_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Change Password', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Verify current password & update DB', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Manage Account Privacy', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Control local & cloud data transparency', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Download My Data (PDF)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Export roadmap & quiz summary as PDF', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.download_rounded, color: AppTheme.matchaBrew),
                    onTap: () async {
                      final path = await QuizReportService.instance.exportUserSummaryPdf(
                        profile: SettingsService.instance.userProfile,
                        courses: CourseTrackingService.instance.enrolledCourses,
                        learningLevel: SettingsService.instance.calculateLearningLevel(),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('PDF saved to $path'),
                          backgroundColor: AppTheme.matchaBrew,
                          behavior: SnackBarBehavior.floating,
                          action: SnackBarAction(
                            label: 'OPEN',
                            textColor: Colors.white,
                            onPressed: () {
                              QuizReportService.instance.openLastDownloadedPdf();
                            },
                          ),
                        ),
                      );
                    },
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
        ),
      ),
    );
  }

  void _openGeneral(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'General',
          builder: (ctx) => _buildSettingsCard([
                  ValueListenableBuilder<String>(
                    valueListenable: SettingsService.instance.languageNotifier,
                    builder: (context, lang, _) {
                      return ListTile(
                        leading: const Icon(Icons.translate_rounded, color: AppTheme.matchaBrew),
                        title: const Text('App Language', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(lang, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LanguageScreen())),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.cleaning_services_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Clear Cache', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Clear locally cached history & roadmap state', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showClearCacheDialog(context),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.storage_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Data & Storage', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Local device storage & cloud sync status', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.new_releases_outlined, color: AppTheme.matchaBrew),
                    title: const Text('App Version', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('v1.0.0', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showInfoDialog(context, 'App Version', 'CuteBuddie / DevJourney v1.0.0'),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.system_update_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Check for Updates', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('You are on the latest version', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showInfoDialog(context, 'Check for Updates', 'Your app is up to date (v1.0.0).'),
                  ),
                ]),
        ),
      ),
    );
  }

  void _openHelpSupport(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'Help & Support',
          builder: (ctx) => _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.support_agent_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Help Center', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Guides on roadmaps, quizzes & daily practice', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpFaqScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.help_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Frequently Asked Questions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Answers to common questions', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpFaqScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.mail_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('Contact Support', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('manbhalodiya22@gmail.com', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showInfoDialog(context, 'Contact Support', 'Reach us anytime at:\nmanbhalodiya22@gmail.com\n\nYou can also use Report a Problem or Send Feedback to message directly.'),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.report_problem_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Report a Problem', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Send directly to manbhalodiya22@gmail.com', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportProblemScreen(mode: 'Problem Report'))),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.feedback_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Send Feedback', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Send suggestions to manbhalodiya22@gmail.com', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportProblemScreen(mode: 'Feedback'))),
                  ),
                ]),
        ),
      ),
    );
  }

  void _openAbout(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SettingsCategoryScreen(
          title: 'About',
          builder: (ctx) => _buildSettingsCard([
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded, color: AppTheme.matchaBrew),
                    title: const Text('About DevJourney', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Mission, features & platform overview', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.apps_rounded, color: AppTheme.matchaBrew),
                    title: const Text('App Information', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('DevJourney v1.0.0 · 99 Subjects · 8 Domains', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.description_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Terms & Conditions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Usage terms and guidelines', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => _showInfoDialog(
                      context,
                      'Terms & Conditions',
                      'This app provides educational roadmaps, quizzes, and daily practice tools for personal learning.',
                    ),
                  ),
                  const Divider(height: 1, indent: 56, endIndent: 16, color: AppTheme.borderLight),
                  ListTile(
                    leading: const Icon(Icons.policy_outlined, color: AppTheme.matchaBrew),
                    title: const Text('Privacy Policy', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('How we protect your data', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                  ),
                ]),
        ),
      ),
    );
  }

  Widget _buildCategoryTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.matchaBrew),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
      onTap: onTap,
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
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return Material(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
              ),
            ),
            child: Column(children: children),
          ),
        );
      },
    );
  }
}


class _SettingsCategoryScreen extends StatelessWidget {
  final String title;
  final WidgetBuilder builder;

  const _SettingsCategoryScreen({
    required this.title,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
        elevation: 0,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: builder(context),
          ),
        ),
      ),
    );
  }
}
