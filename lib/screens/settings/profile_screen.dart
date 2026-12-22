import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/user_profile.dart';
import '../../services/api_service.dart';
import '../../services/local_session_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';
import 'security_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _showChangeNameDialog(UserProfile profile) {
    final usernameController = TextEditingController(text: profile.username);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Change Full Name',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: usernameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final newName = usernameController.text.trim();
                  final updated = profile.copyWith(username: newName);
                  await LocalSessionService.instance.saveUserSession(
                    userId: ApiService.instance.currentUserId,
                    username: newName,
                    email: profile.email,
                    authToken: ApiService.instance.authToken,
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  final synced = await SettingsService.instance.updateUserProfile(updated);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        synced
                            ? 'Name updated successfully'
                            : 'Name updated locally (offline)',
                      ),
                      backgroundColor: AppTheme.matchaBrew,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.matchaBrew),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  static const MethodChannel _filesChannel =
      MethodChannel('com.cutebuddie.app/files');

  Future<void> _pickImageFromDevice(UserProfile profile) async {
    try {
      final pickedPath =
          await _filesChannel.invokeMethod<String>('pickProfileImage');
      if (pickedPath != null && pickedPath.isNotEmpty) {
        String avatarValue = pickedPath;
        try {
          final bytes = await File(pickedPath).readAsBytes();
          if (bytes.length <= 48000) {
            avatarValue = 'data:image/jpeg;base64,${base64Encode(bytes)}';
          }
        } catch (_) {}
        final synced = await SettingsService.instance.updateUserProfile(
          profile.copyWith(avatarUrl: avatarValue),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              synced
                  ? 'Profile picture updated'
                  : 'Profile picture saved locally (will sync when online)',
            ),
            backgroundColor: AppTheme.matchaBrew,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not pick image: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showChangeAvatarDialog(UserProfile profile) {
    const presets = <(String key, IconData icon, String label)>[
      ('preset:code', Icons.code_rounded, 'Coder'),
      ('preset:rocket', Icons.rocket_launch_rounded, 'Builder'),
      ('preset:brain', Icons.psychology_rounded, 'Thinker'),
      ('preset:school', Icons.school_rounded, 'Scholar'),
      ('preset:star', Icons.auto_awesome_rounded, 'Achiever'),
      ('', Icons.person_rounded, 'Initials'),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profile Picture',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _pickImageFromDevice(profile);
                  },
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose Photo from Device'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.matchaBrew,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Or pick an avatar icon',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: presets.map((p) {
                  final selected = profile.avatarUrl == p.$1;
                  return GestureDetector(
                    onTap: () {
                      SettingsService.instance.updateUserProfile(
                        profile.copyWith(avatarUrl: p.$1),
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profile picture updated'),
                          backgroundColor: AppTheme.matchaBrew,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: selected
                              ? AppTheme.matchaBrew
                              : AppTheme.matchaBrew.withValues(alpha: 0.14),
                          child: Icon(
                            p.$2,
                            color: selected ? Colors.white : AppTheme.matchaBrew,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(p.$3, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangePasswordDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SecurityScreen()),
    );
  }

  Widget _buildAvatar(UserProfile profile, String initial) {
    final avatar = profile.avatarUrl.trim();
    if (avatar.startsWith('data:image/') && avatar.contains(',')) {
      try {
        final bytes = base64Decode(avatar.split(',').last);
        return CircleAvatar(
          radius: 42,
          backgroundColor: AppTheme.almond,
          backgroundImage: MemoryImage(bytes),
        );
      } catch (_) {}
    }
    if (!kIsWeb &&
        avatar.isNotEmpty &&
        !avatar.startsWith('preset:') &&
        !avatar.startsWith('http://') &&
        !avatar.startsWith('https://')) {
      final file = File(avatar);
      if (file.existsSync()) {
        return CircleAvatar(
          radius: 42,
          backgroundColor: AppTheme.almond,
          backgroundImage: FileImage(file),
        );
      }
    }
    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      return CircleAvatar(
        radius: 42,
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
      radius: 42,
      backgroundColor: AppTheme.almond,
      child: presetIcon != null
          ? Icon(presetIcon, size: 38, color: AppTheme.eclipse)
          : Text(
              initial,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: AppTheme.eclipse,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: ValueListenableBuilder<UserProfile>(
            valueListenable: SettingsService.instance.profileNotifier,
            builder: (context, profile, _) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  children: [
                    // Avatar Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.borderDark
                              : AppTheme.borderLight,
                        ),
                      ),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () => _showChangeAvatarDialog(profile),
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                _buildAvatar(
                                  profile,
                                  profile.username.isNotEmpty
                                      ? profile.username[0].toUpperCase()
                                      : 'C',
                                ),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.matchaBrew,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: () => _showChangeNameDialog(profile),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    profile.username,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.edit_rounded, size: 16, color: AppTheme.matchaBrew),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                profile.email,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.lock_outline_rounded, size: 13, color: AppTheme.textMuted),
                            ],
                          ),
                          if (profile.bio.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              profile.bio,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textMuted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Active Roadmap & Selected Skills removed per user request
                    // Actions List
                    Material(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.borderDark
                                : AppTheme.borderLight,
                          ),
                        ),
                        child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.photo_camera_outlined, color: AppTheme.matchaBrew),
                            title: const Text('Change Profile Picture', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                            onTap: () => _showChangeAvatarDialog(profile),
                          ),
                          const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                          ListTile(
                            leading: const Icon(Icons.badge_outlined, color: AppTheme.matchaBrew),
                            title: const Text('Change Full Name', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                            onTap: () => _showChangeNameDialog(profile),
                          ),
                          const Divider(height: 1, indent: 16, endIndent: 16, color: AppTheme.borderLight),
                          ListTile(
                            leading: const Icon(Icons.lock_reset_rounded, color: AppTheme.matchaBrew),
                            title: const Text('Change Password', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                            onTap: _showChangePasswordDialog,
                          ),
                        ],
                      ),
                    ),
                  ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
