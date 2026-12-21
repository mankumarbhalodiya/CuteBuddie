package com.example.roadmap

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import java.util.Calendar

class DailyReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "DevJourney Study Reminder"
        val body = intent?.getStringExtra(EXTRA_BODY)
            ?: "Your daily learning & practice questions are ready!"
        val notifId = intent?.getIntExtra(EXTRA_ID, 2001) ?: 2001

        showSystemNotification(context, notifId, title, body)

        // Schedule next day's alarm if daily reminder is still enabled
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY_ENABLED, false)) {
            val hour = prefs.getInt(KEY_HOUR, 9)
            val minute = prefs.getInt(KEY_MINUTE, 0)
            scheduleNextDailyAlarm(context, hour, minute, title, body)
        }
    }

    companion object {
        const val CHANNEL_ID = "cutebuddie_reminders"
        const val CHANNEL_NAME = "Learning & Daily Reminders"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_ID = "notif_id"
        const val PREFS_NAME = "cutebuddie_notif_prefs"
        const val KEY_ENABLED = "daily_enabled"
        const val KEY_HOUR = "daily_hour"
        const val KEY_MINUTE = "daily_minute"
        const val KEY_TITLE = "daily_title"
        const val KEY_BODY = "daily_body"
        private const val DAILY_REQUEST_CODE = 7701

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                    val channel = NotificationChannel(
                        CHANNEL_ID,
                        CHANNEL_NAME,
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Study reminders, daily questions, quiz & streak notifications"
                    }
                    manager.createNotificationChannel(channel)
                }
            }
        }

        fun showSystemNotification(
            context: Context,
            id: Int,
            title: String,
            body: String
        ) {
            ensureChannel(context)
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val contentIntent = PendingIntent.getActivity(context, id, openIntent, pendingFlags)

            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .setContentIntent(contentIntent)
                .build()

            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.notify(id, notification)
        }

        fun scheduleNextDailyAlarm(
            context: Context,
            hour: Int,
            minute: Int,
            title: String,
            body: String
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putBoolean(KEY_ENABLED, true)
                .putInt(KEY_HOUR, hour)
                .putInt(KEY_MINUTE, minute)
                .putString(KEY_TITLE, title)
                .putString(KEY_BODY, body)
                .apply()

            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }

            val intent = Intent(context, DailyReminderReceiver::class.java).apply {
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_ID, DAILY_REQUEST_CODE)
            }
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                DAILY_REQUEST_CODE,
                intent,
                pendingFlags
            )

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    cal.timeInMillis,
                    pendingIntent
                )
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pendingIntent)
            }
        }

        fun cancelDailyAlarm(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ENABLED, false)
                .apply()

            val intent = Intent(context, DailyReminderReceiver::class.java)
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                DAILY_REQUEST_CODE,
                intent,
                pendingFlags
            )
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(pendingIntent)
        }
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED) {
            val prefs = context.getSharedPreferences(
                DailyReminderReceiver.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            if (prefs.getBoolean(DailyReminderReceiver.KEY_ENABLED, false)) {
                val hour = prefs.getInt(DailyReminderReceiver.KEY_HOUR, 9)
                val minute = prefs.getInt(DailyReminderReceiver.KEY_MINUTE, 0)
                val title = prefs.getString(
                    DailyReminderReceiver.KEY_TITLE,
                    "DevJourney Study Reminder"
                ) ?: "DevJourney Study Reminder"
                val body = prefs.getString(
                    DailyReminderReceiver.KEY_BODY,
                    "Your daily learning & practice questions are ready!"
                ) ?: "Your daily learning & practice questions are ready!"
                DailyReminderReceiver.scheduleNextDailyAlarm(context, hour, minute, title, body)
            }
        }
    }
}

