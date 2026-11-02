# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# AudioService, JustAudio & Media3 / ExoPlayer
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.just_audio.** { *; }
-keep class com.google.android.exoplayer2.** { *; }
-keep class androidx.media3.** { *; }
-keep class androidx.media.** { *; }

# SQLite & Storage
-keep class com.tekartik.sqflite.** { *; }
-keep class org.sqlite.** { *; }

# SONIQO Android Components & Home Screen Widgets
-keep class com.example.music_player.MainActivity { *; }
-keep class com.example.music_player.PillWidgetProvider { *; }
-keep class com.example.music_player.TurntableWidgetProvider { *; }
-keep class com.example.music_player.CubeWidgetProvider { *; }
-keep class com.example.music_player.WidgetActionReceiver { *; }
-keep class com.example.music_player.SoniqoWidgetUpdater { *; }

# Android AudioFX Hardware Effects
-keep class android.media.audiofx.Equalizer { *; }
-keep class android.media.audiofx.BassBoost { *; }
-keep class android.media.audiofx.Virtualizer { *; }
-keep class android.media.audiofx.EnvironmentalReverb { *; }
-keep class android.media.audiofx.AudioEffect { *; }

# Play Core deferred components optional warnings
-dontwarn com.google.android.play.core.**
