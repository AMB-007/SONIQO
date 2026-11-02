package com.example.music_player

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Build
import android.view.KeyEvent
import android.widget.RemoteViews
import java.io.File

object SoniqoWidgetUpdater {
    var title: String = "SONIQO Hi-Fi"
    var artist: String = "Offline Music Player"
    var isPlaying: Boolean = false
    var accentColor: Int = Color.parseColor("#D4AF6A")
    var backgroundColor: Int = Color.parseColor("#141416")
    var textColor: Int = Color.parseColor("#F4EFE6")
    var artworkPath: String? = null
    var themeName: String = "Obsidian Gold"

    fun updateAll(context: Context) {
        val appWidgetManager = AppWidgetManager.getInstance(context)

        // Update Pill Widgets
        val pillComponent = ComponentName(context, PillWidgetProvider::class.java)
        val pillIds = appWidgetManager.getAppWidgetIds(pillComponent)
        for (id in pillIds) {
            updatePillWidget(context, appWidgetManager, id)
        }

        // Update Turntable Widgets
        val turntableComponent = ComponentName(context, TurntableWidgetProvider::class.java)
        val turntableIds = appWidgetManager.getAppWidgetIds(turntableComponent)
        for (id in turntableIds) {
            updateTurntableWidget(context, appWidgetManager, id)
        }

        // Update Cube Widgets
        val cubeComponent = ComponentName(context, CubeWidgetProvider::class.java)
        val cubeIds = appWidgetManager.getAppWidgetIds(cubeComponent)
        for (id in cubeIds) {
            updateCubeWidget(context, appWidgetManager, id)
        }
    }

    fun updatePillWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.widget_pill)

        views.setTextViewText(R.id.widget_pill_title, title)
        views.setTextViewText(R.id.widget_pill_artist, artist)
        views.setTextColor(R.id.widget_pill_title, textColor)

        // Toggle Play / Pause icon
        views.setImageViewResource(
            R.id.widget_pill_btn_play,
            if (isPlaying) R.drawable.ic_widget_pause else R.drawable.ic_widget_play
        )

        // Load Artwork if present
        loadArtwork(views, R.id.widget_pill_artwork)

        // Pending Intents
        views.setOnClickPendingIntent(R.id.widget_pill_container, getOpenAppIntent(context))
        views.setOnClickPendingIntent(R.id.widget_pill_btn_play, getMediaPendingIntent(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, "pill_play"))
        views.setOnClickPendingIntent(R.id.widget_pill_btn_next, getMediaPendingIntent(context, KeyEvent.KEYCODE_MEDIA_NEXT, "pill_next"))

        manager.updateAppWidget(widgetId, views)
    }

    fun updateTurntableWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.widget_turntable)

        views.setTextViewText(R.id.widget_turntable_badge, "SONIQO • ${themeName.uppercase()}")
        views.setTextColor(R.id.widget_turntable_badge, accentColor)
        views.setTextViewText(R.id.widget_turntable_title, title)
        views.setTextViewText(R.id.widget_turntable_artist, artist)
        views.setTextColor(R.id.widget_turntable_title, textColor)

        views.setImageViewResource(
            R.id.widget_turntable_btn_play,
            if (isPlaying) R.drawable.ic_widget_pause else R.drawable.ic_widget_play
        )

        loadArtwork(views, R.id.widget_turntable_artwork)

        views.setOnClickPendingIntent(R.id.widget_turntable_container, getOpenAppIntent(context))
        views.setOnClickPendingIntent(R.id.widget_turntable_btn_prev, getMediaPendingIntent(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS, "tt_prev"))
        views.setOnClickPendingIntent(R.id.widget_turntable_btn_play, getMediaPendingIntent(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, "tt_play"))
        views.setOnClickPendingIntent(R.id.widget_turntable_btn_next, getMediaPendingIntent(context, KeyEvent.KEYCODE_MEDIA_NEXT, "tt_next"))

        manager.updateAppWidget(widgetId, views)
    }

    fun updateCubeWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.widget_cube)

        views.setTextViewText(R.id.widget_cube_title, title)
        views.setTextViewText(R.id.widget_cube_artist, artist)
        views.setTextColor(R.id.widget_cube_title, textColor)

        views.setImageViewResource(
            R.id.widget_cube_btn_play,
            if (isPlaying) R.drawable.ic_widget_pause else R.drawable.ic_widget_play
        )

        loadArtwork(views, R.id.widget_cube_artwork)

        views.setOnClickPendingIntent(R.id.widget_cube_container, getOpenAppIntent(context))
        views.setOnClickPendingIntent(R.id.widget_cube_btn_play, getMediaPendingIntent(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, "cube_play"))

        manager.updateAppWidget(widgetId, views)
    }

    private fun loadArtwork(views: RemoteViews, targetImageViewId: Int) {
        val path = artworkPath
        if (path != null && path.isNotEmpty()) {
            val artFile = File(path)
            if (artFile.exists()) {
                try {
                    val bitmap = BitmapFactory.decodeFile(artFile.absolutePath)
                    if (bitmap != null) {
                        views.setImageViewBitmap(targetImageViewId, bitmap)
                        return
                    }
                } catch (_: Exception) {}
            }
        }
        views.setImageViewResource(targetImageViewId, R.drawable.ic_stat_music)
    }

    private fun getOpenAppIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, 0, intent, flags)
    }

    private fun getMediaPendingIntent(context: Context, keyCode: Int, actionTag: String): PendingIntent {
        val intent = Intent(context, WidgetActionReceiver::class.java).apply {
            action = WidgetActionReceiver.ACTION_MEDIA_KEY
            putExtra(WidgetActionReceiver.EXTRA_KEY_CODE, keyCode)
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, keyCode + actionTag.hashCode(), intent, flags)
    }
}

