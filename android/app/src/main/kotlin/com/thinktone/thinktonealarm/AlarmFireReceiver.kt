package com.thinktone.thinktonealarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/// Target of the AlarmManager.setAlarmClock() PendingIntent. Receiving an
/// alarm broadcast is one of the few operations Android still lets a
/// background app perform freely, so this hands off to AlarmFireService
/// right away - starting a foreground service from here is itself allowed,
/// and once that service is running the process counts as foreground,
/// which is what actually lets it open MainActivity a moment later even
/// with the screen unlocked and another app in front.
class AlarmFireReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val payload = intent.getStringExtra(MainActivity.EXTRA_ALARM_PAYLOAD)
        val serviceIntent = Intent(context, AlarmFireService::class.java).apply {
            if (payload != null) putExtra(MainActivity.EXTRA_ALARM_PAYLOAD, payload)
        }
        context.startForegroundService(serviceIntent)
    }
}
