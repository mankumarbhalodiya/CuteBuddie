class NotificationSettings {
  final bool learningReminders;
  final bool dailyReminder;
  final String dailyReminderTime;
  final bool roadmapProgress;
  final bool assessmentReminders;
  final bool learningStreakReminders;
  final bool achievementNotifications;

  const NotificationSettings({
    this.learningReminders = true,
    this.dailyReminder = true,
    this.dailyReminderTime = '09:00 AM',
    this.roadmapProgress = true,
    this.assessmentReminders = true,
    this.learningStreakReminders = true,
    this.achievementNotifications = true,
  });

  NotificationSettings copyWith({
    bool? learningReminders,
    bool? dailyReminder,
    String? dailyReminderTime,
    bool? roadmapProgress,
    bool? assessmentReminders,
    bool? learningStreakReminders,
    bool? achievementNotifications,
  }) {
    return NotificationSettings(
      learningReminders: learningReminders ?? this.learningReminders,
      dailyReminder: dailyReminder ?? this.dailyReminder,
      dailyReminderTime: dailyReminderTime ?? this.dailyReminderTime,
      roadmapProgress: roadmapProgress ?? this.roadmapProgress,
      assessmentReminders: assessmentReminders ?? this.assessmentReminders,
      learningStreakReminders:
          learningStreakReminders ?? this.learningStreakReminders,
      achievementNotifications:
          achievementNotifications ?? this.achievementNotifications,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'learningReminders': learningReminders,
      'dailyReminder': dailyReminder,
      'dailyReminderTime': dailyReminderTime,
      'roadmapProgress': roadmapProgress,
      'assessmentReminders': assessmentReminders,
      'learningStreakReminders': learningStreakReminders,
      'achievementNotifications': achievementNotifications,
    };
  }

  factory NotificationSettings.fromMap(Map<String, dynamic> map) {
    return NotificationSettings(
      learningReminders: map['learningReminders'] as bool? ?? true,
      dailyReminder: map['dailyReminder'] as bool? ?? true,
      dailyReminderTime: map['dailyReminderTime'] as String? ?? '09:00 AM',
      roadmapProgress: map['roadmapProgress'] as bool? ?? true,
      assessmentReminders: map['assessmentReminders'] as bool? ?? true,
      learningStreakReminders:
          map['learningStreakReminders'] as bool? ?? true,
      achievementNotifications:
          map['achievementNotifications'] as bool? ?? true,
    );
  }
}
