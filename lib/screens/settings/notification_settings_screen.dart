import 'package:flutter/material.dart';
import '../../models/notification_settings.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  late bool _learningReminders;
  late bool _dailyReminder;
  late String _dailyTime;
  late bool _roadmapProgress;
  late bool _assessmentReminders;
  late bool _learningStreakReminders;
  late bool _achievementNotifications;

  @override
  void initState() {
    super.initState();
    final current = SettingsService.instance.notificationSettings;
    _learningReminders = current.learningReminders;
    _dailyReminder = current.dailyReminder;
    _dailyTime = current.dailyReminderTime;
    _roadmapProgress = current.roadmapProgress;
    _assessmentReminders = current.assessmentReminders;
    _learningStreakReminders = current.learningStreakReminders;
    _achievementNotifications = current.achievementNotifications;
  }

  void _updateSettings({AppNotificationCategory? triggeredCategory, String? label}) {
    final updated = NotificationSettings(
      learningReminders: _learningReminders,
      dailyReminder: _dailyReminder,
      dailyReminderTime: _dailyTime,
      roadmapProgress: _roadmapProgress,
      assessmentReminders: _assessmentReminders,
      learningStreakReminders: _learningStreakReminders,
      achievementNotifications: _achievementNotifications,
    );
    SettingsService.instance.updateNotificationSettings(updated);
    if (triggeredCategory != null && label != null) {
      NotificationService.instance.notify(
        category: triggeredCategory,
        title: '$label Enabled',
        body: 'You will receive real-time alerts for $label.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              Text(
                'Study & Milestone Reminders',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Stay on track with your active roadmaps and scheduled assessments.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),

              Material(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.borderDark
                          : AppTheme.borderLight,
                    ),
                  ),
                  child: Column(
                  children: [
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Learning Reminders', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Nudges to complete your planned daily study time', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _learningReminders,
                      onChanged: (val) {
                        setState(() => _learningReminders = val);
                        _updateSettings(
                          triggeredCategory: val ? AppNotificationCategory.learningReminder : null,
                          label: 'Learning Reminders',
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Daily Question Reminder', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('Scheduled for $_dailyTime', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _dailyReminder,
                      onChanged: (val) {
                        setState(() => _dailyReminder = val);
                        _updateSettings(
                          triggeredCategory: val ? AppNotificationCategory.dailyQuestion : null,
                          label: 'Daily Question Reminder',
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Roadmap Progress Updates', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Notifications when new milestones are unlocked', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _roadmapProgress,
                      onChanged: (val) {
                        setState(() => _roadmapProgress = val);
                        _updateSettings(
                          triggeredCategory: val ? AppNotificationCategory.roadmapProgress : null,
                          label: 'Roadmap Progress Updates',
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Quiz Notifications', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Real-time alerts on quiz completion & checkpoints', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _assessmentReminders,
                      onChanged: (val) {
                        setState(() => _assessmentReminders = val);
                        _updateSettings(
                          triggeredCategory: val ? AppNotificationCategory.quiz : null,
                          label: 'Quiz Notifications',
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Learning Streak Reminder', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Stay alerted to protect your daily streak', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _learningStreakReminders,
                      onChanged: (val) {
                        setState(() => _learningStreakReminders = val);
                        _updateSettings(
                          triggeredCategory: val ? AppNotificationCategory.streak : null,
                          label: 'Learning Streak Reminder',
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Achievement Notifications', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Celebrate high quiz scores & completed roadmaps', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _achievementNotifications,
                      onChanged: (val) {
                        setState(() => _achievementNotifications = val);
                        _updateSettings(
                          triggeredCategory: val ? AppNotificationCategory.achievement : null,
                          label: 'Achievement Notifications',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
              const SizedBox(height: 20),

              // Info card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.borderDark
                        : AppTheme.borderLight,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.notifications_active_outlined, color: AppTheme.matchaBrew, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Notification preferences are saved directly to your device and respected locally.',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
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
