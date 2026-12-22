import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.borderDark
                        : AppTheme.borderLight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.privacy_tip_outlined, color: AppTheme.matchaBrew, size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Your Privacy & Data',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'CuteBuddie respects your privacy and handles your account and learning data transparently.\n\n'
                      '• Account Information: We collect your name, email address, and optional profile photo to personalize your experience and sync your account.\n\n'
                      '• Learning & Quiz Data: Your enrolled subjects, roadmap milestones, daily practice streaks, and quiz scores are synced securely over HTTPS/TLS so you can access them across sessions.\n\n'
                      '• No Ad Tracking: CuteBuddie does not use third-party advertising networks or background location tracking.\n\n'
                      '• Account Deletion: You can permanently delete your account and all associated data anytime from Settings → Privacy & Security → Delete Account, or at cutebuddie.onrender.com/delete-account.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.textSecondaryDark
                            : AppTheme.textSecondary,
                        height: 1.55,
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
