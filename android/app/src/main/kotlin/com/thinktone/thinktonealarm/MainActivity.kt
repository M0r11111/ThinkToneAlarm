package com.thinktone.thinktonealarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.thinktone.thinktonealarm/native"
    private var channel: MethodChannel? = null

    companion object {
        const val EXTRA_ALARM_PAYLOAD = "alarm_payload"

        /// Payload of an alarm-launched intent that arrived before the
        /// Dart side was ready to receive it; Dart polls it at startup.
        var pendingAlarmPayload: String? = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleAlarmIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleAlarmIntent(intent)
    }

    private fun handleAlarmIntent(intent: Intent?) {
        val payload = intent?.getStringExtra(EXTRA_ALARM_PAYLOAD) ?: return
        intent.removeExtra(EXTRA_ALARM_PAYLOAD)
        pendingAlarmPayload = payload
        // If the Dart side is already up it handles the ring immediately
        // and we can drop the pending copy; otherwise (cold start) Dart
        // collects it via takePendingAlarmPayload once initialized.
        channel?.invokeMethod(
            "alarmFired",
            payload,
            object : MethodChannel.Result {
                override fun success(result: Any?) {
                    pendingAlarmPayload = null
                }

                override fun error(code: String, msg: String?, details: Any?) {}

                override fun notImplemented() {}
            }
        )
    }

    /// Goes through AlarmFireReceiver -> AlarmFireService rather than
    /// straight to the activity: Android 14 no longer reliably lets a
    /// setAlarmClock() PendingIntent open an activity directly from the
    /// background (confirmed via `adb shell dumpsys alarm`, which shows
    /// backgroundActivityAllowed=false on a direct getActivity() intent).
    /// Routing through a foreground service first is the pattern that
    /// still works.
    private fun activityAlarmIntent(id: Int, payload: String?): PendingIntent {
        val intent = Intent(this, AlarmFireReceiver::class.java).apply {
            if (payload != null) putExtra(EXTRA_ALARM_PAYLOAD, payload)
        }
        return PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        )
        channel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "takePendingAlarmPayload" -> {
                    val payload = pendingAlarmPayload
                    pendingAlarmPayload = null
                    result.success(payload)
                }
                "scheduleActivityAlarm" -> {
                    try {
                        val id = call.argument<Number>("id")!!.toInt()
                        val epochMillis =
                            call.argument<Number>("epochMillis")!!.toLong()
                        val payload = call.argument<String>("payload")!!
                        val am = getSystemService(ALARM_SERVICE) as AlarmManager
                        val pi = activityAlarmIntent(id, payload)
                        am.setAlarmClock(
                            AlarmManager.AlarmClockInfo(epochMillis, pi),
                            pi
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "cancelActivityAlarm" -> {
                    try {
                        val id = call.argument<Number>("id")!!.toInt()
                        val am = getSystemService(ALARM_SERVICE) as AlarmManager
                        val pi = activityAlarmIntent(id, null)
                        am.cancel(pi)
                        pi.cancel()
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "isIgnoringBatteryOptimizations" -> {
                    val pm = getSystemService(POWER_SERVICE) as PowerManager
                    result.success(pm.isIgnoringBatteryOptimizations(packageName))
                }
                "requestIgnoreBatteryOptimizations" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        // Some OEM builds block the direct request dialog;
                        // fall back to the full battery optimization list.
                        try {
                            startActivity(
                                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            )
                            result.success(true)
                        } catch (e2: Exception) {
                            result.success(false)
                        }
                    }
                }
                "openAutoStartSettings" -> {
                    result.success(openAutoStartSettings())
                }
                "canDrawOverlays" -> {
                    result.success(Settings.canDrawOverlays(this))
                }
                "requestDrawOverlays" -> {
                    try {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "setMaxAlarmVolume" -> {
                    val am = getSystemService(AUDIO_SERVICE) as AudioManager
                    val previous = am.getStreamVolume(AudioManager.STREAM_ALARM)
                    try {
                        am.setStreamVolume(
                            AudioManager.STREAM_ALARM,
                            am.getStreamMaxVolume(AudioManager.STREAM_ALARM),
                            0
                        )
                    } catch (_: Exception) {
                        // Some DND configurations forbid volume changes;
                        // playback still happens at the current level.
                    }
                    result.success(previous)
                }
                "setAlarmVolume" -> {
                    val am = getSystemService(AUDIO_SERVICE) as AudioManager
                    try {
                        am.setStreamVolume(
                            AudioManager.STREAM_ALARM,
                            call.arguments as Int,
                            0
                        )
                    } catch (_: Exception) {
                    }
                    result.success(true)
                }
                "openAppSettings" -> {
                    try {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /// Tries the known vendor-specific "autostart"/"startup manager" screens
    /// (ColorOS first, since this project targets an OPPO device), falling
    /// back to the app details page where the user can reach it manually.
    private fun openAutoStartSettings(): Boolean {
        val candidates = listOf(
            // OPPO ColorOS
            ComponentName(
                "com.coloros.safecenter",
                "com.coloros.safecenter.permission.startup.StartupAppListActivity"
            ),
            ComponentName(
                "com.coloros.safecenter",
                "com.coloros.safecenter.startupapp.StartupAppListActivity"
            ),
            ComponentName(
                "com.oplus.battery",
                "com.oplus.battery.optimize.OptimizeSettingActivity"
            ),
            // Xiaomi MIUI
            ComponentName(
                "com.miui.securitycenter",
                "com.miui.permcenter.autostart.AutoStartManagementActivity"
            ),
            // Vivo
            ComponentName(
                "com.vivo.permissionmanager",
                "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"
            ),
            // Huawei
            ComponentName(
                "com.huawei.systemmanager",
                "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
            ),
        )
        for (component in candidates) {
            try {
                val intent = Intent().apply {
                    setComponent(component)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // Try the next vendor screen.
            }
        }
        return try {
            startActivity(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$packageName")
                )
            )
            true
        } catch (e: Exception) {
            false
        }
    }
}
