package id.nekonaru.talos

import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Forwards links shared from other apps (text/plain) to Flutter, both at
 * cold start and while the activity is running.
 */
class IntentBridge {
    companion object {
        const val ACTION_SHORTCUT = "id.nekonaru.talos.SHORTCUT"
    }

    private var eventSink: EventChannel.EventSink? = null
    private var intentChannel: MethodChannel? = null
    // Shares delivered before Dart subscribes are buffered and replayed on
    // onListen, so no cold-start share is dropped in that gap.
    private val bufferedUrls = mutableListOf<String>()
    // App shortcuts (search, downloads, pause) from a cold start wait here
    // until Flutter asks for them.
    private var pendingShortcut: String? = null

    fun attach(flutterEngine: FlutterEngine, initialIntent: Intent?) {
        var pendingUrl = extractShareUrl(initialIntent)
        pendingShortcut = extractShortcut(initialIntent)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.nekonaru.talos/intent")
        intentChannel = channel
        channel
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialPendingUrl" -> {
                        result.success(pendingUrl)
                        pendingUrl = null
                    }
                    "getInitialShortcut" -> {
                        result.success(pendingShortcut)
                        pendingShortcut = null
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "id.nekonaru.talos/intent/share")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    if (bufferedUrls.isNotEmpty()) {
                        // One batch event keeps every shared link instead of
                        // letting the last one overwrite the others.
                        events?.success(bufferedUrls.joinToString("\n"))
                        bufferedUrls.clear()
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }

    fun onNewIntent(intent: Intent?) {
        val shortcut = extractShortcut(intent)
        if (shortcut != null) {
            pendingShortcut = shortcut
            // The app is already running here, so ask Flutter to apply it now.
            intentChannel?.invokeMethod("shortcut", shortcut)
            return
        }
        val url = extractShareUrl(intent) ?: return
        val sink = eventSink
        if (sink != null) {
            sink.success(url)
        } else {
            // Dart has not subscribed yet (cold start). Keep the links and
            // replay them when the event channel is listened to.
            bufferedUrls.add(url)
        }
    }

    private fun extractShortcut(intent: Intent?): String? {
        if (intent?.action != ACTION_SHORTCUT) return null
        val shortcut = intent.getStringExtra("shortcut") ?: return null
        // The activity is exported, so any app can send this intent. Only the
        // three known ids are honored.
        return if (shortcut in setOf("search", "downloads", "pause", "toggle_queue")) shortcut else null
    }

    private fun extractShareUrl(intent: Intent?): String? {
        if (intent?.action == Intent.ACTION_VIEW) {
            // Deep links: talos://download?url=... is forwarded raw for
            // Dart to resolve, http(s) links the user opened with Talos
            // are forwarded as-is. The scheme check keeps unrelated VIEW
            // intents (files, geo, ...) out of the URL field.
            val data = intent.data ?: return null
            return when (data.scheme) {
                "talos" -> data.toString()
                "http", "https" -> data.toString()
                else -> null
            }
        }
        if (intent?.action != Intent.ACTION_SEND) return null
        val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim() ?: return null
        // Share sheets can deliver a whole list. Forward every URL so Home can
        // offer the existing batch flow instead of keeping only the first one.
        val matches = Regex("https?://\\S+").findAll(text).map { it.value }.toList()
        if (matches.isNotEmpty()) return matches.joinToString("\n")
        return if (text.startsWith("http://") || text.startsWith("https://")) text else null
    }
}
