package com.example.music_player

import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import androidx.annotation.NonNull
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val EQUALIZER_CHANNEL = "com.soniqo.equalizer"
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null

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
                                "bassBoostSupported" to (bassBoost?.strengthSupported ?: false)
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
                "release" -> {
                    releaseEffects()
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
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
    }

    override fun onDestroy() {
        releaseEffects()
        super.onDestroy()
    }
}
