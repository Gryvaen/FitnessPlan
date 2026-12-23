package com.fitnessplan.fitness_plan

import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var pendingRingtoneResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fitness_plan/network")
            .setMethodCallHandler { call, result ->
                if (call.method != "isConnected") {
                    result.notImplemented()
                } else {
                    try {
                        val manager = getSystemService(android.net.ConnectivityManager::class.java)
                        val network = manager.activeNetwork
                        val connected = if (network == null) false else manager.getNetworkCapabilities(network)
                            ?.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_INTERNET)
                        result.success(connected)
                    } catch (_: Exception) {
                        result.success(null)
                    }
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RestTimerAlarmScheduler.CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> {
                        val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong()
                        val title = call.argument<String>("title")
                        val body = call.argument<String>("body")
                        val dismissLabel = call.argument<String>("dismissLabel")
                        val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                        val vibrationEnabled = call.argument<Boolean>("vibrationEnabled") ?: true
                        val countdownTitle = call.argument<String>("countdownTitle")
                            ?: getString(R.string.reminder_alarm_rest)
                        if (triggerAtMillis == null || title == null || body == null || dismissLabel == null ||
                            (!soundEnabled && !vibrationEnabled)) {
                            result.error("invalid_arguments", "Missing alarm arguments", null)
                            return@setMethodCallHandler
                        }
                        RestTimerAlarmScheduler.schedule(
                            this, triggerAtMillis, title, body, dismissLabel,
                            soundEnabled, vibrationEnabled, countdownTitle,
                        )
                        result.success(null)
                    }
                    "cancel" -> {
                        RestTimerAlarmScheduler.cancel(this)
                        result.success(null)
                    }
                    "takeLastDelayMs" -> result.success(RestTimerAlarmScheduler.takeLastDelayMs(this))
                    "canScheduleExactAlarms" -> {
                        val alarms = getSystemService(android.app.AlarmManager::class.java)
                        result.success(android.os.Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms())
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WorkoutReminderScheduler.CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAll" -> {
                        val rawItems = call.argument<List<*>>("items")
                        if (rawItems == null) {
                            result.error("invalid_arguments", "Missing items", null)
                            return@setMethodCallHandler
                        }
                        val items = rawItems.mapNotNull { entry ->
                            val map = entry as? Map<*, *> ?: return@mapNotNull null
                            val id = (map["id"] as? Number)?.toInt()
                            val triggerAtMillis = (map["triggerAtMillis"] as? Number)?.toLong()
                            val title = map["title"] as? String
                            val body = map["body"] as? String
                            val channelId = map["channelId"] as? String
                            val channelName = map["channelName"] as? String
                            val sound = map["sound"] as? Boolean
                            val soundUri = map["soundUri"] as? String
                            if (id == null || triggerAtMillis == null || title == null ||
                                body == null || channelId == null || channelName == null || sound == null
                            ) {
                                null
                            } else {
                                WorkoutReminderScheduler.ReminderItem(
                                    id, triggerAtMillis, title, body, channelId, channelName, sound, soundUri,
                                )
                            }
                        }
                        val staleChannelIds =
                            (call.argument<List<*>>("staleChannelIds") ?: emptyList<Any?>())
                                .filterIsInstance<String>()
                        val schedule = WorkoutReminderScheduler.scheduleAll(this, items, staleChannelIds)
                        result.success(mapOf(
                            "scheduled" to schedule.scheduled,
                            "failed" to schedule.failed,
                        ))
                    }
                    "cancelAll" -> {
                        WorkoutReminderScheduler.cancelAll(this)
                        result.success(null)
                    }
                    "alarmStatus" -> {
                        val alarms = getSystemService(android.app.AlarmManager::class.java)
                        val notifications = getSystemService(android.app.NotificationManager::class.java)
                        result.success(mapOf(
                            "exact" to (android.os.Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()),
                            "fullScreen" to (android.os.Build.VERSION.SDK_INT < 34 || notifications.canUseFullScreenIntent()),
                        ))
                    }
                    "missedReminders" ->
                        result.success(WorkoutReminderScheduler.missedReminders(this))
                    "acknowledgeMissedReminders" -> {
                        WorkoutReminderScheduler.acknowledgeMissed(this)
                        result.success(null)
                    }
                    "scheduleStatus" -> {
                        val schedule = WorkoutReminderScheduler.scheduleStatus(this)
                        result.success(mapOf(
                            "scheduled" to schedule.scheduled,
                            "failed" to schedule.failed,
                        ))
                    }
                    "isAggressiveOem" -> result.success(DeviceReliability.isAggressiveOem())
                    "isBackgroundRestricted" -> result.success(DeviceReliability.isBackgroundRestricted(this))
                    "isIgnoringBatteryOptimizations" ->
                        result.success(DeviceReliability.isIgnoringBatteryOptimizations(this))
                    "requestIgnoreBatteryOptimizations" -> {
                        try {
                            startActivity(DeviceReliability.batteryOptimizationIntent(this))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("unavailable", e.message, null)
                        }
                    }
                    "openAutoStartSettings" -> {
                        try {
                            val destination = DeviceReliability.openAutoStartSettings(this)
                            result.success(destination.wireValue)
                        } catch (e: Exception) {
                            result.error("settings_unavailable", e.message, null)
                        }
                    }
                    "pickRingtone" -> {
                        val currentUri = call.argument<String>("currentUri")
                        pendingRingtoneResult = result
                        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                            putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                            putExtra(
                                RingtoneManager.EXTRA_RINGTONE_DEFAULT_URI,
                                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
                            )
                            if (currentUri != null) {
                                putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(currentUri))
                            }
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, RINGTONE_PICKER_REQUEST_CODE)
                        } catch (e: Exception) {
                            pendingRingtoneResult = null
                            result.error("picker_unavailable", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, StepCounterBridge.CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setStepService" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        StepCounterService.setEnabled(applicationContext, enabled)
                        result.success(null)
                    }
                    "isStepServiceEnabled" ->
                        result.success(StepCounterService.isEnabled(applicationContext))
                    else -> StepCounterBridge.handle(this, call, result)
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ApkDownloader.CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enqueue" -> {
                        val url = call.argument<String>("url")
                        val fileName = call.argument<String>("fileName")
                        if (url == null || fileName == null) {
                            result.error("invalid_arguments", "Missing url/fileName", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(ApkDownloader.enqueue(applicationContext, url, fileName, call.argument<Number>("size")?.toLong() ?: 0L, call.argument<String>("sha256") ?: ""))
                        } catch (e: Exception) {
                            result.error("enqueue_failed", e.message, null)
                        }
                    }
                    "verify" -> {
                        val id = call.argument<Number>("downloadId")?.toLong()
                        if (id == null) { result.success(false) } else {
                            Thread {
                                val valid = try { ApkDownloader.verify(applicationContext, id) } catch (_: Exception) { false }
                                runOnUiThread { result.success(valid) }
                            }.start()
                        }
                    }
                    "query" -> {
                        val id = call.argument<Number>("downloadId")?.toLong()
                        if (id == null) {
                            result.error("invalid_arguments", "Missing downloadId", null)
                            return@setMethodCallHandler
                        }
                        result.success(ApkDownloader.query(applicationContext, id))
                    }
                    "cancel" -> {
                        call.argument<Number>("downloadId")?.toLong()?.let {
                            ApkDownloader.cancel(applicationContext, it)
                        }
                        result.success(null)
                    }
                    "dismissInstallNotification" -> {
                        ApkDownloadCompleteReceiver.dismissNotification(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // Re-arm the background counter after a cold start / app update.
        StepCounterService.startIfEnabled(applicationContext)
    }

    override fun onResume() {
        super.onResume()
        ApkDownloadCompleteReceiver.appVisible = true
    }

    override fun onPause() {
        ApkDownloadCompleteReceiver.appVisible = false
        super.onPause()
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != RINGTONE_PICKER_REQUEST_CODE) return
        val result = pendingRingtoneResult ?: return
        pendingRingtoneResult = null
        val uri = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        if (uri == null) {
            result.success(mapOf("uri" to null, "title" to null))
            return
        }
        val title = try {
            RingtoneManager.getRingtone(this, uri)?.getTitle(this)
        } catch (_: Exception) {
            null
        }
        result.success(mapOf("uri" to uri.toString(), "title" to title))
    }

    companion object {
        private const val RINGTONE_PICKER_REQUEST_CODE = 4271
    }
}
