package com.example.music_player

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer
import android.media.audiofx.EnvironmentalReverb
import android.media.audiofx.AudioEffect
import java.io.File
import java.io.FileWriter
import java.io.PrintWriter
import java.io.StringWriter
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.annotation.NonNull
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val EQUALIZER_CHANNEL = "com.soniqo.equalizer"
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var reverb: EnvironmentalReverb? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setupNativeCrashHandler()
        createNotificationChannel()
    }

    private fun setupNativeCrashHandler() {
        val defaultHandler = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
            try {
                val crashFile = File(filesDir, "soniqo_native_crash.log")
                val sw = StringWriter()
                val pw = PrintWriter(sw)
                throwable.printStackTrace(pw)
                val time = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(Date())
                val logEntry = "[$time] [Native/JVM Crash] Thread: ${thread.name}\n${sw}\n----------------------------------------\n"
                FileWriter(crashFile, true).use { it.write(logEntry) }
            } catch (_: Exception) {}
            defaultHandler?.uncaughtException(thread, throwable)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            try {
                notificationManager.deleteNotificationChannel("com.soniqo.playback.audio")
                notificationManager.deleteNotificationChannel("com.soniqo.playback.audio_v2")
                notificationManager.deleteNotificationChannel("com.soniqo.playback.audio_v3")
            } catch (_: Exception) {}

            val channelId = "com.soniqo.playback.audio_v4"
            val channel = NotificationChannel(
                channelId,
                "SONIQO Playback",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "SONIQO Music Player background playback controls"
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            notificationManager.createNotificationChannel(channel)
        }
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine? {
        return AudioServicePlugin.getFlutterEngine(context)
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EQUALIZER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "attachEqualizer" -> {
                    val sessionId = call.argument<Int>("audioSessionId") ?: 0
                    try {
                        releaseEffects()
                        equalizer = Equalizer(0, sessionId).apply {
                            enabled = true
                        }
                        try {
                            bassBoost = BassBoost(0, sessionId).apply {
                                enabled = true
                            }
                        } catch (_: Exception) {
                            bassBoost = null
                        }

                        try {
                            if (isAudioEffectAvailable(AudioEffect.EFFECT_TYPE_VIRTUALIZER)) {
                                virtualizer = Virtualizer(0, sessionId).apply {
                                    enabled = true
                                }
                            }
                        } catch (_: Exception) {
                            virtualizer = null
                        }

                        try {
                            if (isAudioEffectAvailable(AudioEffect.EFFECT_TYPE_ENV_REVERB)) {
                                reverb = EnvironmentalReverb(0, sessionId).apply {
                                    enabled = true
                                }
                            }
                        } catch (_: Exception) {
                            reverb = null
                        }

                        val numBands = equalizer!!.numberOfBands.toInt()
                        val range = equalizer!!.bandLevelRange
                        val minLevel = range[0].toInt() // in millibels (mB), e.g. -1500
                        val maxLevel = range[1].toInt() // in millibels (mB), e.g. +1500

                        val bands = mutableListOf<Map<String, Any>>()
                        for (i in 0 until numBands) {
                            val bandShort = i.toShort()
                            val centerFreq = equalizer!!.getCenterFreq(bandShort) // in mHz
                            val currentLevel = equalizer!!.getBandLevel(bandShort).toInt()
                            bands.add(
                                mapOf(
                                    "band" to i,
                                    "centerFreq" to centerFreq,
                                    "currentLevel" to currentLevel
                                )
                            )
                        }

                        result.success(
                            mapOf(
                                "supported" to true,
                                "numBands" to numBands,
                                "minLevel" to minLevel,
                                "maxLevel" to maxLevel,
                                "bands" to bands,
                                "bassBoostSupported" to (bassBoost?.strengthSupported ?: false),
                                "virtualizerSupported" to (virtualizer?.strengthSupported ?: false),
                                "reverbSupported" to (reverb != null)
                            )
                        )
                    } catch (e: Exception) {
                        result.error("ATTACH_ERROR", "Failed to attach hardware Equalizer: ${e.message}", null)
                    }
                }
                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    try {
                        equalizer?.enabled = enabled
                        bassBoost?.enabled = enabled
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SET_ENABLED_ERROR", e.message, null)
                    }
                }
                "setBandLevel" -> {
                    val band = call.argument<Int>("band")?.toShort() ?: 0
                    val level = call.argument<Int>("level")?.toShort() ?: 0
                    try {
                        equalizer?.setBandLevel(band, level)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SET_BAND_ERROR", e.message, null)
                    }
                }
                "setBassBoost" -> {
                    val strength = call.argument<Int>("strength")?.toShort() ?: 0
                    try {
                        bassBoost?.setStrength(strength)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SET_BASS_ERROR", e.message, null)
                    }
                }
                "setVirtualizerStrength" -> {
                    val strength = call.argument<Int>("strength")?.toShort() ?: 0
                    try {
                        virtualizer?.setStrength(strength)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SET_VIRT_ERROR", e.message, null)
                    }
                }
                "setReverbPreset" -> {
                    val preset = call.argument<String>("preset") ?: "Off"
                    try {
                        when (preset) {
                            "Studio" -> {
                                reverb?.roomLevel = -1000
                                reverb?.roomHFLevel = -100
                                reverb?.decayTime = 1490
                            }
                            "Jazz Cellar" -> {
                                reverb?.roomLevel = -1000
                                reverb?.roomHFLevel = -200
                                reverb?.decayTime = 2690
                            }
                            "Concert Hall" -> {
                                reverb?.roomLevel = -1000
                                reverb?.roomHFLevel = -500
                                reverb?.decayTime = 4240
                            }
                            "Arena" -> {
                                reverb?.roomLevel = -1000
                                reverb?.roomHFLevel = -1000
                                reverb?.decayTime = 7000
                            }
                            else -> {
                                reverb?.roomLevel = -9000
                            }
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SET_REVERB_ERROR", e.message, null)
                    }
                }
                "setSpatialEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    try {
                        virtualizer?.enabled = enabled
                        reverb?.enabled = enabled
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SET_SPATIAL_ERROR", e.message, null)
                    }
                }
                "release" -> {
                    releaseEffects()
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        val WIDGET_CHANNEL = "com.soniqo.widget"
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val title = call.argument<String>("title") ?: "SONIQO"
                    val artist = call.argument<String>("artist") ?: "Offline Music Player"
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    val accentHex = call.argument<String>("accentHex") ?: "#FFFFFF"
                    val bgHex = call.argument<String>("bgHex") ?: "#000000"
                    val textHex = call.argument<String>("textHex") ?: "#FFFFFF"
                    val artworkPath = call.argument<String>("artworkPath")

                    SoniqoWidgetUpdater.title = title
                    SoniqoWidgetUpdater.artist = artist
                    SoniqoWidgetUpdater.isPlaying = isPlaying
                    try {
                        SoniqoWidgetUpdater.accentColor = android.graphics.Color.parseColor(accentHex)
                        SoniqoWidgetUpdater.backgroundColor = android.graphics.Color.parseColor(bgHex)
                        SoniqoWidgetUpdater.textColor = android.graphics.Color.parseColor(textHex)
                    } catch (_: Exception) {}
                    SoniqoWidgetUpdater.artworkPath = artworkPath
                    SoniqoWidgetUpdater.updateAll(this@MainActivity)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        val POWER_CHANNEL = "com.soniqo.power"
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, POWER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "acquireWakeLock" -> {
                    acquireWakeLock()
                    result.success(true)
                }
                "releaseWakeLock" -> {
                    releaseWakeLock()
                    result.success(true)
                }
                "requestIgnoreBatteryOptimizations" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        try {
                            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                            if (!powerManager.isIgnoringBatteryOptimizations(packageName)) {
                                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                                startActivity(intent)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }
                "isIgnoringBatteryOptimizations" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(powerManager.isIgnoringBatteryOptimizations(packageName))
                    } else {
                        result.success(true)
                    }
                }
                else -> result.notImplemented()
            }
        }

        val DIAGNOSTICS_CHANNEL = "com.soniqo.diagnostics"
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DIAGNOSTICS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getHistoricalExitReasons" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        try {
                            val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                            val reasons = am.getHistoricalProcessExitReasons(packageName, 0, 20)
                            val list = mutableListOf<Map<String, Any?>>()
                            for (record in reasons) {
                                val reasonStr = when (record.reason) {
                                    ApplicationExitInfo.REASON_ANR -> "ANR"
                                    ApplicationExitInfo.REASON_CRASH -> "CRASH"
                                    ApplicationExitInfo.REASON_CRASH_NATIVE -> "CRASH_NATIVE"
                                    ApplicationExitInfo.REASON_LOW_MEMORY -> "LOW_MEMORY"
                                    ApplicationExitInfo.REASON_USER_REQUESTED -> "USER_REQUESTED"
                                    ApplicationExitInfo.REASON_USER_STOPPED -> "USER_STOPPED"
                                    ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE -> "EXCESSIVE_RESOURCE_USAGE"
                                    ApplicationExitInfo.REASON_EXIT_SELF -> "EXIT_SELF"
                                    ApplicationExitInfo.REASON_SIGNALED -> "SIGNALED"
                                    ApplicationExitInfo.REASON_INITIALIZATION_FAILURE -> "INITIALIZATION_FAILURE"
                                    ApplicationExitInfo.REASON_PERMISSION_CHANGE -> "PERMISSION_CHANGE"
                                    ApplicationExitInfo.REASON_OTHER -> "OTHER"
                                    else -> "UNKNOWN (${record.reason})"
                                }
                                list.add(mapOf(
                                    "reason" to reasonStr,
                                    "reasonCode" to record.reason,
                                    "timestamp" to record.timestamp,
                                    "description" to (record.description ?: ""),
                                    "importance" to record.importance,
                                    "status" to record.status,
                                    "pss" to record.pss,
                                    "rss" to record.rss,
                                    "processName" to (record.processName ?: "")
                                ))
                            }
                            result.success(list)
                        } catch (e: Exception) {
                            result.error("DIAGNOSTICS_ERROR", e.message, null)
                        }
                    } else {
                        result.success(emptyList<Map<String, Any?>>())
                    }
                }
                "getNativeCrashLog" -> {
                    try {
                        val crashFile = File(filesDir, "soniqo_native_crash.log")
                        if (crashFile.exists()) {
                            val content = crashFile.readText()
                            crashFile.delete()
                            result.success(content)
                        } else {
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun releaseEffects() {
        try {
            equalizer?.release()
        } catch (_: Exception) {}
        equalizer = null

        try {
            bassBoost?.release()
        } catch (_: Exception) {}
        bassBoost = null

        try {
            virtualizer?.release()
        } catch (_: Exception) {}
        virtualizer = null

        try {
            reverb?.release()
        } catch (_: Exception) {}
        reverb = null
    }

    private fun isAudioEffectAvailable(type: UUID): Boolean {
        return try {
            val effects = AudioEffect.queryEffects() ?: return false
            effects.any { it.type == type }
        } catch (_: Exception) {
            false
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null

    private fun acquireWakeLock() {
        try {
            if (wakeLock == null) {
                val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                wakeLock = powerManager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "SONIQO:PlaybackWakeLock")
            }
            if (wakeLock?.isHeld == false) {
                wakeLock?.acquire(2 * 60 * 60 * 1000L) // 2-hour max safety timeout
            }
        } catch (_: Exception) {}
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {}
    }

    override fun onDestroy() {
        if (isFinishing) {
            releaseEffects()
            releaseWakeLock()
        }
        super.onDestroy()
    }
}
