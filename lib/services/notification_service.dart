import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'settings_service.dart';

enum AppNotificationCategory {
  learningReminder,
  dailyQuestion,
  quiz,
  streak,
  roadmapProgress,
  achievement,
}

class AppNotificationItem {
  final String id;
  final AppNotificationCategory category;
  final String title;
  final String body;
  final DateTime timestamp;

  const AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.timestamp,
  });
}

/// Real-time in-app notification & reminder scheduler that respects each
/// user-defined toggle in [NotificationSettings].
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const MethodChannel _notifChannel =
      MethodChannel('com.cutebuddie.app/notifications');

  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  final ValueNotifier<List<AppNotificationItem>> historyNotifier =
      ValueNotifier<List<AppNotificationItem>>([]);

  Timer? _schedulerTimer;
  String? _lastDailyReminderDateKey;
  final Map<String, DateTime> _recentNotifyTimes = {};

  Future<void> init() async {
    startScheduler();
    try {
      await _notifChannel.invokeMethod('requestPermission');
    } catch (_) {}
    await syncScheduledReminders();
  }

  Future<void> syncScheduledReminders() async {
    final s = SettingsService.instance.notificationSettings;
    final enabled = s.learningReminders || s.dailyReminder;
    final totalMinutes = _parseTimeToMinutes(s.dailyReminderTime);
    final hour = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;
    try {
      await _notifChannel.invokeMethod('scheduleDaily', {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
        'title': 'CuteBuddie Daily Reminder',
        'body':
            'Time for your ${SettingsService.instance.learningPreferences.dailyLearningTime} study session & daily questions!',
      });
    } catch (_) {}
  }

  void startScheduler() {
    _schedulerTimer?.cancel();
    _schedulerTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkScheduledReminders(),
    );
  }

  void dispose() {
    _schedulerTimer?.cancel();
    _schedulerTimer = null;
  }

  Future<void> cancelDailyReminder() async {
    _lastDailyReminderDateKey = null;
    try {
      await _notifChannel.invokeMethod('scheduleDaily', {
        'enabled': false,
        'hour': 9,
        'minute': 0,
        'title': 'CuteBuddie Daily Reminder',
        'body': '',
      });
    } catch (_) {}
  }

  bool isCategoryEnabled(AppNotificationCategory category) {
    final s = SettingsService.instance.notificationSettings;
    switch (category) {
      case AppNotificationCategory.learningReminder:
        return s.learningReminders;
      case AppNotificationCategory.dailyQuestion:
        return s.dailyReminder;
      case AppNotificationCategory.quiz:
        return s.assessmentReminders;
      case AppNotificationCategory.streak:
        return s.learningStreakReminders;
      case AppNotificationCategory.roadmapProgress:
        return s.roadmapProgress;
      case AppNotificationCategory.achievement:
        return s.achievementNotifications;
    }
  }

  void _checkScheduledReminders() {
    // On Android, DailyReminderReceiver handles the scheduled daily notification
    // so we avoid firing duplicate notifications from the Dart timer.
    if (!kIsWeb) return;

    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';
    if (_lastDailyReminderDateKey == todayKey) return;

    final s = SettingsService.instance.notificationSettings;
    final targetMinutes = _parseTimeToMinutes(s.dailyReminderTime);
    final nowMinutes = now.hour * 60 + now.minute;

    if (nowMinutes >= targetMinutes && nowMinutes <= targetMinutes + 5) {
      _lastDailyReminderDateKey = todayKey;
      if (s.learningReminders || s.dailyReminder) {
        notify(
          category: s.dailyReminder
              ? AppNotificationCategory.dailyQuestion
              : AppNotificationCategory.learningReminder,
          title: 'CuteBuddie Daily Reminder',
          body:
              'Time for your ${SettingsService.instance.learningPreferences.dailyLearningTime} study session & daily questions!',
        );
      }
    }
  }

  int _parseTimeToMinutes(String timeStr) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$', caseSensitive: false)
        .firstMatch(timeStr.trim());
    if (match == null) return 9 * 60;
    var hour = int.tryParse(match.group(1) ?? '9') ?? 9;
    final minute = int.tryParse(match.group(2) ?? '0') ?? 0;
    final period = (match.group(3) ?? '').toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return hour * 60 + minute;
  }

  /// Sends a real-time in-app notification if the user has enabled [category].
  void notify({
    required AppNotificationCategory category,
    required String title,
    required String body,
    bool force = false,
  }) {
    if (!force && !isCategoryEnabled(category)) return;

    final dedupKey = '${category.name}::$title';
    final now = DateTime.now();
    final last = _recentNotifyTimes[dedupKey];
    if (last != null && now.difference(last) < const Duration(seconds: 3)) {
      return;
    }
    _recentNotifyTimes[dedupKey] = now;

    final item = AppNotificationItem(
      id: now.microsecondsSinceEpoch.toString(),
      category: category,
      title: title,
      body: body,
      timestamp: now,
    );
    historyNotifier.value = [item, ...historyNotifier.value.take(29)];

    // Use a stable ID per category so Android updates instead of stacking duplicates
    _notifChannel.invokeMethod('showNow', {
      'id': 100 + category.index,
      'title': title,
      'body': body,
    }).catchError((_) => null);

    final messenger = scaffoldMessengerKey.currentState;
    if (messenger != null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.eclipse,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              const Icon(Icons.notifications_active_rounded,
                  color: AppTheme.matchaBrew, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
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
}

