import 'package:flutter/material.dart';
import '../../services/assessment_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class AccountDataScreen extends StatelessWidget {
  const AccountDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Account Data'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              const Text(
                'Data Stored on Device',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Review your local data footprint and manage local caches.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),

              // Storage Stats Card
              ValueListenableBuilder(
                valueListenable: AssessmentService.instance.historyNotifier,
                builder: (context, history, _) {
                  final profile = SettingsService.instance.userProfile;
                  final prefs = SettingsService.instance.learningPreferences;

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DataRow(label: 'Assessment History Records', value: '${history.length} attempts'),
                        const Divider(height: 16, color: AppTheme.inputFill),
                        _DataRow(label: 'Active Roadmap', value: profile.activeRoadmap),
                        const Divider(height: 16, color: AppTheme.inputFill),
                        _DataRow(label: 'Daily Study Commitment', value: prefs.dailyLearningTime),
                        const Divider(height: 16, color: AppTheme.inputFill),
                        _DataRow(label: 'Storage Mode', value: 'Device Local Storage'),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Actions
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
                    ListTile(
                      leading: const Icon(Icons.download_rounded, color: AppTheme.matchaBrew),
                      title: const Text('Export Data Summary', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: const Text('View a formatted summary of your local profile and history', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                      onTap: () {
                        final history = AssessmentService.instance.history;
                        final profile = SettingsService.instance.userProfile;
                        showDialog(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            backgroundColor: AppTheme.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            title: const Text('Data Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            content: SingleChildScrollView(
                              child: Text(
                                'User: ${profile.username} (${profile.email})\n'
                                'Active Roadmap: ${profile.activeRoadmap}\n'
                                'Completed Assessments: ${history.length}\n\n'
                                '${history.map((h) => "• ${h.skillTitle}: ${h.percentage.toInt()}% (${h.level.displayName}) on ${h.completedAt.toIso8601String().split('T')[0]}").join("\n")}',
                                style: const TextStyle(fontSize: 12, height: 1.45, fontFamily: 'monospace'),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogCtx),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                    ListTile(
                      leading: const Icon(Icons.cleaning_services_rounded, color: Colors.orangeAccent),
                      title: const Text('Clear Assessment History', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: const Text('Removes all completed quiz results from this device', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            backgroundColor: AppTheme.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            title: const Text('Clear History?'),
                            content: const Text('Are you sure you want to clear your local assessment history? This action cannot be undone.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogCtx),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  AssessmentService.instance.clearHistory();
                                  Navigator.pop(dialogCtx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('Assessment history cleared'),
                                      backgroundColor: AppTheme.matchaBrew,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                child: const Text('Clear History'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.cloud_off_rounded, color: AppTheme.matchaBrew, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Cloud sync repository abstractions are pre-configured and ready to connect to Firebase or Supabase in upcoming versions.',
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

class _DataRow extends StatelessWidget {
  final String label;
  final String value;

  const _DataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
      ],
    );
  }
}
