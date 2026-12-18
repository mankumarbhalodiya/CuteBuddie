import 'package:flutter/material.dart';
import '../../models/notification_settings.dart';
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

  @override
  void initState() {
    super.initState();
    final current = SettingsService.instance.notificationSettings;
    _learningReminders = current.learningReminders;
    _dailyReminder = current.dailyReminder;
    _dailyTime = current.dailyReminderTime;
    _roadmapProgress = current.roadmapProgress;
    _assessmentReminders = current.assessmentReminders;
  }

  void _updateSettings() {
    final updated = NotificationSettings(
      learningReminders: _learningReminders,
      dailyReminder: _dailyReminder,
      dailyReminderTime: _dailyTime,
      roadmapProgress: _roadmapProgress,
      assessmentReminders: _assessmentReminders,
    );
    SettingsService.instance.updateNotificationSettings(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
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
              const Text(
                'Study & Milestone Reminders',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Stay on track with your active roadmaps and scheduled assessments.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),

              Material(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderLight),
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
                        _updateSettings();
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Daily Study Reminder', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('Scheduled for $_dailyTime', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _dailyReminder,
                      onChanged: (val) {
                        setState(() => _dailyReminder = val);
                        _updateSettings();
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
                        _updateSettings();
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    SwitchListTile(
                      activeThumbColor: AppTheme.matchaBrew,
                      title: const Text('Assessment Reminders', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Periodic checkpoints to re-test your knowledge growth', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      value: _assessmentReminders,
                      onChanged: (val) {
                        setState(() => _assessmentReminders = val);
                        _updateSettings();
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
                  color: AppTheme.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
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
