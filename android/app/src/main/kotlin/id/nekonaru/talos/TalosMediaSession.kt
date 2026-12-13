package id.nekonaru.talos

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Lock-screen media controls for the built-in player (framework
 * MediaSession, no extra dependency). Flutter pushes title/playing/
 * position state; transport actions from the notification, lock screen,
 * or headset buttons come back over the media MethodChannel as
 * "mediaAction" calls the player handles.
 *
 * This is deliberately separate from the foreground download service
 * notification: the media notification only exists while the player
 * screen is open and is cancelled when it closes.
 */
class TalosMediaSession(private val context: Context) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var session: MediaSession? = null

    fun attach(flutterEngine: FlutterEngine) {
        instance = this
        val mediaChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        )
        channel = mediaChannel
        mediaChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "setMediaState" -> {
                    val title = call.argument<String>("title") ?: ""
                    val playing = call.argument<Boolean>("playing") ?: false
                    val positionMs = call.argument<Int>("positionMs") ?: 0
                    val durationMs = call.argument<Int>("durationMs") ?: 0
                    setState(title, playing, positionMs.toLong(), durationMs.toLong())
                    result.success(true)
                }
                "hideMediaSession" -> {
                    hide()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun setState(title: String, playing: Boolean, positionMs: Long, durationMs: Long) {
        val active = ensureSession()
        val metadata = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
        if (durationMs > 0) {
            metadata.putLong(MediaMetadata.METADATA_KEY_DURATION, durationMs)
        }
        active.setMetadata(metadata.build())
        val state = if (playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED
        active.setPlaybackState(
            PlaybackState.Builder()
                .setState(state, positionMs, if (playing) 1f else 0f)
                .build(),
        )
        showNotification(title, playing, active)
    }

    fun hide() {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(NOTIFICATION_ID)
        } catch (_: Exception) {
        }
        try {
            session?.isActive = false
            session?.release()
        } catch (_: Exception) {
        }
        session = null
    }

    fun dispatch(action: String, positionMs: Long? = null) {
        mainHandler.post {
            try {
                val args = HashMap<String, Any?>()
                args["action"] = action
                if (positionMs != null) args["positionMs"] = positionMs.toInt()
                channel?.invokeMethod("mediaAction", args)
            } catch (_: Exception) {
                // The engine may be detached; the next state push resyncs.
            }
        }
    }

    private fun ensureSession(): MediaSession {
        session?.let { return it }
        val created = MediaSession(context, "TalosPlayer")
        created.setCallback(
            object : MediaSession.Callback() {
                override fun onPlay() = dispatch("play")
                override fun onPause() = dispatch("pause")
                override fun onSkipToNext() = dispatch("next")
                override fun onSkipToPrevious() = dispatch("previous")
                override fun onSeekTo(pos: Long) = dispatch("seekTo", pos)
            },
        )
        created.isActive = true
        session = created
        return created
    }

    private fun showNotification(title: String, playing: Boolean, mediaSession: MediaSession) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val existing = nm.getNotificationChannel(CHANNEL_ID)
                if (existing == null) {
                    nm.createNotificationChannel(
                        NotificationChannel(CHANNEL_ID, "Media", NotificationManager.IMPORTANCE_LOW),
                    )
                }
            }
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }
            val style = Notification.MediaStyle()
                .setMediaSession(mediaSession.sessionToken)
                .setShowActionsInCompactView(0, 1, 2)
            val notification = builder
                .setContentTitle(title)
                .setSmallIcon(context.applicationInfo.icon)
                .setOngoing(true)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setStyle(style)
                .addAction(
                    Notification.Action(
                        android.R.drawable.ic_media_previous,
                        "Previous",
                        pendingIntent("previous"),
                    ),
                )
                .addAction(
                    Notification.Action(
                        if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                        if (playing) "Pause" else "Play",
                        pendingIntent(if (playing) "pause" else "play"),
                    ),
                )
                .addAction(
                    Notification.Action(
                        android.R.drawable.ic_media_next,
                        "Next",
                        pendingIntent("next"),
                    ),
                )
                .build()
            nm.notify(NOTIFICATION_ID, notification)
        } catch (_: Exception) {
            // A media notification is decoration: playback never depends on it.
        }
    }

    private fun pendingIntent(action: String): PendingIntent {
        val intent = Intent(context, TalosMediaActionReceiver::class.java)
            .setAction("id.nekonaru.talos.media.$action")
        return PendingIntent.getBroadcast(
            context,
            action.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    companion object {
        const val CHANNEL = "id.nekonaru.talos/media"
        private const val CHANNEL_ID = "talos_media"
        private const val NOTIFICATION_ID = 4815

        @Volatile
        var instance: TalosMediaSession? = null
    }
}

/** Forwards notification action taps into the live media session. */
class TalosMediaActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action?.substringAfterLast('.') ?: return
        if (action !in setOf("play", "pause", "next", "previous")) return
        TalosMediaSession.instance?.dispatch(action)
    }
}
