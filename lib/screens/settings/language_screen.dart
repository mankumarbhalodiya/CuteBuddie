import 'package:flutter/material.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Language'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<String>(
            valueListenable: SettingsService.instance.languageNotifier,
            builder: (context, currentLang, _) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final cardBg = Theme.of(context).cardColor;
              final textPrimary = Theme.of(context).colorScheme.onSurface;
              final textSecondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondary;
              final borderCol = isDark ? AppTheme.borderDark : AppTheme.borderLight;
              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                children: [
                  Text(
                    'App Language',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select your preferred display language for roadmaps and assessments.',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                  const SizedBox(height: 14),

                  Material(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderCol),
                      ),
                      child: InkWell(
                        onTap: () => SettingsService.instance.setLanguage('English'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Icon(
                                currentLang == 'English' ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: currentLang == 'English' ? AppTheme.matchaBrew : AppTheme.textMuted,
                                size: 20,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('English (US)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textPrimary)),
                                    const SizedBox(height: 2),
                                    Text('Primary supported language', style: TextStyle(fontSize: 12, color: textSecondary)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Future Localization Note
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : AppTheme.inputFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderCol),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.translate_rounded, color: AppTheme.matchaBrew, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Additional international language packs (Spanish, French, German, Hindi, Japanese) are currently in curation and will become available in future updates.',
                            style: TextStyle(fontSize: 12, color: textSecondary, height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
