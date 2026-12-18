import 'package:flutter/material.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Appearance'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: SettingsService.instance.themeModeNotifier,
            builder: (context, currentMode, _) {
              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                children: [
                  const Text(
                    'Theme & Display',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose how Cutebuddie looks on your device.',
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
                          _ThemeOptionTile(
                            title: 'System Default',
                            subtitle: 'Automatically adapts to device appearance',
                            isSelected: currentMode == ThemeMode.system,
                            onTap: () => SettingsService.instance.setThemeMode(ThemeMode.system),
                          ),
                          const Divider(height: 1, indent: 50, endIndent: 16, color: AppTheme.borderLight),
                          _ThemeOptionTile(
                            title: 'Light Theme',
                            subtitle: 'Crisp almond cream & matcha styling',
                            isSelected: currentMode == ThemeMode.light,
                            onTap: () => SettingsService.instance.setThemeMode(ThemeMode.light),
                          ),
                          const Divider(height: 1, indent: 50, endIndent: 16, color: AppTheme.borderLight),
                          _ThemeOptionTile(
                            title: 'Dark Theme',
                            subtitle: 'Deep forest eclipse & warm almond accents',
                            isSelected: currentMode == ThemeMode.dark,
                            onTap: () => SettingsService.instance.setThemeMode(ThemeMode.dark),
                          ),
                        ],
                      ),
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

class _ThemeOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionTile({
    required this.title,
    required this.subtitle,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

