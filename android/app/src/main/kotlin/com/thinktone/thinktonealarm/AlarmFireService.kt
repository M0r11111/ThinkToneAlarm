package com.thinktone.thinktonealarm

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

/// Runs just long enough to launch MainActivity with foreground privileges
/// (see AlarmFireReceiver for why this indirection is needed on Android
/// 14/ColorOS), then stops itself - the real alarm notification (sound,
/// vibration, full-screen intent) already comes from AlarmScheduler.
class AlarmFireService : Service() {
    companion object {
        private const val CHANNEL_ID = "alarm_launch_service"
        private const val NOTIFICATION_ID = 900001
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(NOTIFICATION_ID, buildNotification())

        val payload = intent?.getStringExtra(MainActivity.EXTRA_ALARM_PAYLOAD)
        val activityIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (payload != null) putExtra(MainActivity.EXTRA_ALARM_PAYLOAD, payload)
        }
        try {
            startActivity(activityIntent)
        } catch (_: Exception) {
            // Still blocked despite the foreground-service exemption; the
            // notification itself is the fallback path for the user.
        }

        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf(startId)
        return START_NOT_STICKY
    }

    private fun buildNotification(): android.app.Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "Запуск будильника",
                        NotificationManager.IMPORTANCE_MIN
                    )
                )
            }
        }
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Будильник")
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .build()
    }
}
