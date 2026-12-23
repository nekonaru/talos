package id.nekonaru.talos

import android.app.Application
import android.os.Handler
import android.os.Looper
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

/**
 * Bridge between Flutter and the embedded Python runtime.
 *
 * All Python calls run on background threads. The Python side buffers raw
 * yt-dlp lines per task; a pump thread polls `drain` and forwards the lines
 * to Flutter over the event channel. No Java object is ever passed into
 * Python, so JNI/proxy attribute lookups cannot fail. The Dart side parses
 * the lines with the same parser used for desktop subprocesses.
 */
class TalosEngineBridge(private val application: Application) {
    private var eventSink: EventChannel.EventSink? = null
    // Events emitted while Dart is between subscriptions (e.g. a fast task
    // finishing during the gap between two sequential downloads) are buffered
    // and replayed on the next onListen, so the queue cannot hang forever.
    private val pendingEvents = java.util.concurrent.ConcurrentLinkedQueue<Map<String, Any?>>()
    private val mainHandler = Handler(Looper.getMainLooper())
    // Short calls share a bounded pool: spamming probes must not create
    // hundreds of threads that all block on the Python lock.
    private val workerPool = Executors.newFixedThreadPool(4)
    // Status, setup and cancel must never queue behind a long probe or a
    // stuck custom command, so they get their own small pool.
    private val controlPool = Executors.newFixedThreadPool(2)

    fun attach(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val method = MethodChannel(messenger, "id.nekonaru.talos/engine")
        val events = EventChannel(messenger, "id.nekonaru.talos/engine/events")

        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                if (events != null) {
                    var buffered: Map<String, Any?>?
                    while (true) {
                        buffered = pendingEvents.poll() ?: break
                        events.success(buffered)
                    }
                }
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        method.setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> {
                    controlPool.execute {
                        val status = statusMap()
                        mainHandler.post { result.success(status) }
                    }
                }
                "setup" -> {
                    controlPool.execute {
                        ensureStartedCatching()
                        val ok = statusMap()["ready"] as? Boolean ?: false
                        mainHandler.post { result.success(ok) }
                    }
                }
                "probe" -> {
                    val url = call.argument<String>("url")
                    // The same transport values a download uses, so a site
                    // that needs login can be inspected before queueing.
                    val proxy = call.argument<String>("proxy") ?: ""
                    val cookiesPath = call.argument<String>("cookiesPath") ?: ""
                    val userAgent = call.argument<String>("userAgent") ?: ""
                    val customHeaders = call.argument<String>("customHeaders") ?: ""
                    val forceIpv4 = call.argument<Boolean>("forceIpv4") ?: false
                    if (url.isNullOrEmpty()) {
                        result.error("bad_args", "A url is required", null)
                        return@setMethodCallHandler
                    }
                    workerPool.execute {
                        val output = try {
                            ensureStarted()
                            Python.getInstance().getModule("talos_engine").callAttr(
                                "probe", url, proxy, cookiesPath, userAgent, customHeaders, forceIpv4
                            )?.toString()
                        } catch (e: Exception) {
                            android.util.Log.e("TalosEngine", "probe failed")
                            null
                        }
                        mainHandler.post {
                            if (output != null && output.isNotEmpty()) {
                                result.success(output)
                            } else {
                                result.error("probe_failed", "Could not read media information", null)
                            }
                        }
                    }
                }
                "start" -> {
                    val taskId = call.argument<String>("taskId")
                    val args = call.argument<List<String>>("args") ?: emptyList()
                    val merge = call.argument<Boolean>("merge") ?: false
                    if (taskId.isNullOrEmpty()) {
                        result.error("bad_args", "A taskId is required", null)
                        return@setMethodCallHandler
                    }
                    val argvJson = JSONArray(args).toString()
                    val finished = AtomicBoolean(false)
                    val outcome = AtomicReference<Map<String, Any?>>(null)
                    Thread {
                        try {
                            ensureStarted()
                            Python.getInstance().getModule("talos_engine").callAttr("init", taskId)
                            val raw = Python.getInstance().getModule("talos_engine")
                                .callAttr("run", taskId, argvJson, merge)?.toString()
                            outcome.set(parseStatus(raw))
                        } catch (e: Exception) {
                            outcome.set(
                                mapOf(
                                    "event" to "error",
                                    "message" to (e.message ?: "Engine crashed"),
                                ),
                            )
                        } finally {
                            finished.set(true)
                        }
                    }.start()
                    Thread {
                        while (true) {
                            drainAndEmit(taskId)
                            if (finished.get()) {
                                drainAndEmit(taskId)
                                val final = outcome.get() ?: mapOf(
                                    "event" to "error",
                                    "message" to "Engine crashed",
                                )
                                sendEvent(taskId, final + ("taskId" to taskId))
                                try {
                                    Python.getInstance().getModule("talos_engine").callAttr("cleanup", taskId)
                                } catch (_: Exception) {
                                    // The Python interpreter may be gone; nothing to clean up.
                                }
                                break
                            }
                            Thread.sleep(60)
                        }
                    }.start()
                    result.success(true)
                }
                "cancel" -> {
                    val taskId = call.argument<String>("taskId")
                    if (!taskId.isNullOrEmpty()) {
                        controlPool.execute {
                            try {
                                ensureStarted()
                                val engine = Python.getInstance().getModule("talos_engine")
                                // Stop an in-flight FFmpegKit merge as well as
                                // the yt-dlp line pump. Cancel only marks a
                                // flag inside Python, which cannot interrupt a
                                // blocking FFmpegKit call on its own.
                                try {
                                    engine.callAttr("cancel_merge", taskId)
                                } catch (_: Exception) {
                                    // No merge is active for this task.
                                }
                                engine.callAttr("cancel", taskId)
                            } catch (_: Exception) {
                                // Nothing to cancel; the task either never started or is already done.
                            }
                        }
                    }
                    result.success(true)
                }
                "list_subtitle_tracks" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    if (filePath.isNullOrEmpty()) {
                        result.success("[]")
                        return@setMethodCallHandler
                    }
                    workerPool.execute {
                        val output = try {
                            ensureStarted()
                            Python.getInstance().getModule("talos_engine")
                                .callAttr("list_subtitle_tracks", filePath)?.toString() ?: "[]"
                        } catch (e: Exception) {
                            "[]"
                        }
                        mainHandler.post { result.success(output) }
                    }
                }
                "extract_subtitle" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val streamIndex = call.argument<Int>("streamIndex") ?: -1
                    val outputPath = call.argument<String>("outputPath") ?: ""
                    if (filePath.isEmpty() || outputPath.isEmpty() || streamIndex < 0) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    workerPool.execute {
                        val ok = try {
                            ensureStarted()
                            val status = Python.getInstance().getModule("talos_engine")
                                .callAttr("extract_subtitle", filePath, streamIndex, outputPath)?.toString()
                            status == "ok"
                        } catch (e: Exception) {
                            false
                        }
                        mainHandler.post { result.success(ok) }
                    }
                }
                "cancel_custom" -> {
                    controlPool.execute {
                        try {
                            ensureStarted()
                            Python.getInstance().getModule("talos_engine").callAttr("cancel_custom")
                        } catch (_: Exception) {
                            // No custom command is running.
                        }
                    }
                    result.success(true)
                }
                "custom" -> {
                    // Already tokenized on the Dart side: Python must not
                    // re-split and reinterpret the arguments.
                    val argsJson = call.argument<String>("args") ?: "[]"
                    val workingDir = call.argument<String>("workingDir")
                    workerPool.execute {
                        val output = try {
                            ensureStarted()
                            Python.getInstance().getModule("talos_engine").callAttr("custom", argsJson, workingDir)?.toString() ?: ""
                        } catch (e: Exception) {
                            "Command failed: ${e.message}"
                        }
                        mainHandler.post { result.success(output) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun drainAndEmit(taskId: String) {
        val json = try {
            Python.getInstance().getModule("talos_engine").callAttr("drain", taskId)?.toString() ?: "[]"
        } catch (_: Exception) {
            return
        }
        try {
            val items = JSONArray(json)
            for (i in 0 until items.length()) {
                val item = items.optJSONArray(i) ?: continue
                when (item.optString(0)) {
                    "line" -> sendEvent(
                        taskId,
                        mapOf("taskId" to taskId, "event" to "line", "line" to item.optString(1)),
                    )
                }
            }
        } catch (_: Exception) {
            // Malformed buffer payload; drop it, yt-dlp keeps running.
        }
    }

    private fun parseStatus(raw: String?): Map<String, Any?> {
        if (raw.isNullOrEmpty()) {
            return mapOf("event" to "error", "message" to "Engine returned no result")
        }
        return try {
            val obj = JSONObject(raw)
            when (obj.optString("status")) {
                "done" -> {
                    // A playlist merge produces one output per entry. Forward
                    // them all, otherwise only the last file is saved and the
                    // rest are orphaned in private storage.
                    val array = obj.optJSONArray("outputs")
                    val outputs = mutableListOf<String>()
                    if (array != null) {
                        for (i in 0 until array.length()) {
                            val value = array.optString(i)
                            if (value.isNotEmpty()) outputs.add(value)
                        }
                    }
                    mapOf("event" to "done", "outputs" to outputs)
                }
                "cancelled" -> mapOf("event" to "cancelled")
                else -> mapOf(
                    "event" to "error",
                    "message" to obj.optString("message", "Download failed"),
                )
            }
        } catch (_: Exception) {
            mapOf("event" to "error", "message" to "Engine returned an invalid result")
        }
    }

    private fun sendEvent(taskId: String, event: Map<String, Any?>) {
        val full = if (event.containsKey("taskId")) event else event + ("taskId" to taskId)
        mainHandler.post {
            if (eventSink != null) {
                eventSink?.success(full)
            } else {
                // Keep only a small tail so a long unsubscribed period cannot
                // grow the buffer without bound.
                if (pendingEvents.size >= 64) pendingEvents.poll()
                pendingEvents.add(full)
            }
        }
    }

    internal fun ensureStarted() {
        // @Synchronized locks on this instance, but a new bridge is created on
        // every FlutterEngine configuration. Two engines could both observe
        // Python as stopped and both call start(). Use a process-wide lock.
        synchronized(PYTHON_START_LOCK) {
            if (!Python.isStarted()) {
                Python.start(AndroidPlatform(application))
            }
        }
    }

    private fun ensureStartedCatching() {
        try {
            ensureStarted()
        } catch (_: Exception) {
        }
    }

    private fun statusMap(): Map<String, Any?> {
        return try {
            ensureStarted()
            val version = Python.getInstance().getModule("talos_engine").callAttr("version")?.toString()
            mapOf("ready" to true, "version" to version, "managed" to true)
        } catch (e: Exception) {
            mapOf("ready" to false, "version" to null, "managed" to true)
        }
    }

    companion object {
        private val PYTHON_START_LOCK = Any()
    }
}
