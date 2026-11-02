package com.example.music_player

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.view.KeyEvent

class WidgetActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_MEDIA_KEY = "com.soniqo.widget.ACTION_MEDIA_KEY"
        const val EXTRA_KEY_CODE = "extra_key_code"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_MEDIA_KEY) {
            val keyCode = intent.getIntExtra(EXTRA_KEY_CODE, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)

            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null) {
                val downEvent = KeyEvent(KeyEvent.ACTION_DOWN, keyCode)
                val upEvent = KeyEvent(KeyEvent.ACTION_UP, keyCode)
                audioManager.dispatchMediaKeyEvent(downEvent)
                audioManager.dispatchMediaKeyEvent(upEvent)
            }

            // If it was play/pause, toggle state optimistically for instant visual feedback
            if (keyCode == KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE) {
                SoniqoWidgetUpdater.isPlaying = !SoniqoWidgetUpdater.isPlaying
                SoniqoWidgetUpdater.updateAll(context)
            }
        }
    }
}

