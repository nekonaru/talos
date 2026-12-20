package id.nekonaru.talos

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.os.BatteryManager
import android.os.Build
import android.os.StatFs
import android.provider.MediaStore
import android.content.ContentValues
import android.content.ContentResolver
import android.os.Environment
import android.Manifest
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Bridge to Android's Storage Access Framework so users can pick any
 * writable folder (for example the public Downloads folder) and Talos
 * writes downloads into a "Talos" child directory inside the picked tree,
 * so the user can pick the public Downloads folder and get
 * Downloads/Talos/<file>. If the picked folder is itself already named
 * Talos, downloads are written directly into it.
 *
 * Method channels:
 * - "pickTree"    opens the system folder picker; persists READ+WRITE URI
 *                 grant; returns the URI string (null when cancelled).
 * - "clearTree"   forgets the persisted tree; downloads fall back to
 *                 the public Downloads folder (or private storage).
 * - "getTreeUri"  returns the currently persisted URI string ("" when unset).
 * - "copyToTree"  copies a local file into the picked tree; never overwrites,
 *                 a " (N)"-style unique name is chosen; returns the new
 *                 content URI ("" on failure).
 * - "saveToDownloads"
 *                 writes a local file into the public Downloads/Talos folder.
 *                 API 29+: MediaStore insert, no permission needed.
 *                 API 24-28: direct path write, needs WRITE_EXTERNAL_STORAGE
 *                 (requested on first launch). Never overwrites; a unique
 *                 "name(N).ext" is chosen. Returns true on success.
 * - "requestFirstLaunchPermissions"
 *                 asks for notifications and the correct storage/media
 *                 permissions for the API level, together, once per install.
 * - "androidSdkInt" returns the platform SDK integer.
 * - "deleteInTree" deletes a file by display name from the picked tree.
 * - "deleteUri"   deletes a document by its full URI (O(1)).
 */
class TalosStorageBridge(private val context: Context) {
    private val mediaSession = TalosMediaSession(context.applicationContext)
    private val mainHandler = Handler(Looper.getMainLooper())
    // File copies can be many gigabytes, so they never run on the platform
    // (main) thread. One worker keeps copies ordered and bounded.
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private var pendingResult: MethodChannel.Result? = null
    @Volatile
    private var treeUriString: String? = null
    private var hostActivity: Activity? = null

    init {
        // Imported copies are consumed soon after the pick that made them.
        // Anything a week old is leftover from a crash or an abandoned
        // task, so it is deleted once per process start.
        cleanupImportedFiles()
    }

    /** Deletes imported copies older than [maxAgeMs]. Best effort. */
    private fun cleanupImportedFiles(maxAgeMs: Long = 7L * 24 * 60 * 60 * 1000) {
        try {
            val cutoff = System.currentTimeMillis() - maxAgeMs
            java.io.File(context.filesDir, "imported").listFiles()?.forEach { file ->
                if (file.isFile && file.lastModified() < cutoff) {
                    file.delete()
                }
            }
        } catch (_: Exception) {
            // Cleanup must never block startup.
        }
    }

    /** Runs [work] off the main thread and delivers its result on it. */
    private fun <T> runInBackground(result: MethodChannel.Result, work: () -> T?) {
        ioExecutor.execute {
            val value = try {
                work()
            } catch (_: Exception) {
                null
            }
            mainHandler.post {
                try {
                    result.success(value)
                } catch (_: Exception) {
                    // The engine may be detached by now.
                }
            }
        }
    }

    companion object {
        const val CHANNEL = "id.nekonaru.talos/storage"
        const val PICK_TREE = 9001
        const val PICK_FILE = 9003
        const val REQUEST_FIRST_LAUNCH = 9002
        private const val PREFS = "talos_storage_prefs"
        private const val KEY_TREE = "treeUri"
        private const val KEY_PROMPTED = "permissionsPrompted"

        private fun mimeFor(fileName: String): String {
            val lower = fileName.lowercase()
            return when {
                lower.endsWith(".mp4") -> "video/mp4"
                lower.endsWith(".3gp") -> "video/3gpp"
                lower.endsWith(".3g2") -> "video/3gpp2"
                lower.endsWith(".mov") -> "video/quicktime"
                lower.endsWith(".m4a") -> "audio/mp4"
                lower.endsWith(".mkv") -> "video/x-matroska"
                lower.endsWith(".webm") -> "video/webm"
                lower.endsWith(".mp3") -> "audio/mpeg"
                lower.endsWith(".flac") -> "audio/flac"
                lower.endsWith(".opus") -> "audio/opus"
                lower.endsWith(".ogg") -> "audio/ogg"
                lower.endsWith(".mka") -> "audio/x-matroska"
                lower.endsWith(".aac") -> "audio/aac"
                else -> "application/octet-stream"
            }
        }
    }

    fun attach(flutterEngine: FlutterEngine, activity: Activity) {
        hostActivity = activity
        mediaSession.attach(flutterEngine)
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        treeUriString = prefs.getString(KEY_TREE, null)
        val stored = treeUriString
        if (stored != null) {
            // Validating a persisted tree is a ContentResolver query, possibly
            // on a slow or cloud-backed provider: never block the first frame.
            ioExecutor.execute {
                val tree = try {
                    DocumentFile.fromTreeUri(context, Uri.parse(stored))
                } catch (_: Exception) {
                    null
                }
                if (tree == null || !tree.isDirectory || !tree.exists()) {
                    if (treeUriString == stored) {
                        treeUriString = null
                        prefs.edit().remove(KEY_TREE).apply()
                    }
                }
            }
        }
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickTree" -> {
                    // One picker at a time: a second picker would deliver its
                    // result to the wrong Dart future.
                    if (pendingResult != null) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    pendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                        addFlags(
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
                        )
                    }
                    try {
                        activity.startActivityForResult(intent, PICK_TREE)
                    } catch (e: Exception) {
                        // No document picker on this device: release the Dart
                        // future instead of leaving it pending forever.
                        val pending = pendingResult
                        pendingResult = null
                        pending?.error("pick_failed", e.message, null)
                    }
                }
                "pickFile" -> {
                    // One picker at a time, same guard as pickTree: a
                    // second picker would deliver to the wrong future.
                    if (pendingResult != null) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    pendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = call.argument<String>("mimeType") ?: "*/*"
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    try {
                        activity.startActivityForResult(intent, PICK_FILE)
                    } catch (e: Exception) {
                        val pending = pendingResult
                        pendingResult = null
                        pending?.error("pick_failed", e.message, null)
                    }
                }
                "copyUriToAppFile" -> {
                    val uriString = call.argument<String>("uri") ?: ""
                    runInBackground(result) { copyUriToAppFile(uriString) }
                }
                "clearTree" -> {
                    val previous = treeUriString
                    if (!previous.isNullOrEmpty()) {
                        releaseTreePermission(Uri.parse(previous))
                    }
                    treeUriString = null
                    prefs.edit().remove(KEY_TREE).apply()
                    result.success(null)
                }
                "getTreeUri" -> result.success(treeUriString ?: "")
                "permissionStatus" -> result.success(permissionStatus())
                "openAppSettings" -> result.success(openAppSettings())
                "isWifi" -> result.success(isOnWifi())
                "isBatteryLow" -> result.success(
                    isBatteryLow(call.argument<Int>("threshold") ?: 20),
                )
                "isCharging" -> result.success(isCharging())
                "freeSpaceMb" -> result.success(freeSpaceMb(call.argument<String>("path")))
                "copyToTree" -> {
                    val localPath = call.argument<String>("localPath") ?: ""
                    val displayName = call.argument<String>("displayName") ?: ""
                    runInBackground(result) { copyToTree(localPath, displayName) }
                }
                "saveToDownloads" -> {
                    val localPath = call.argument<String>("localPath") ?: ""
                    val displayName = call.argument<String>("displayName") ?: ""
                    runInBackground(result) { saveToDownloads(localPath, displayName) }
                }
                "requestFirstLaunchPermissions" -> result.success(requestFirstLaunchPermissions())
                "androidSdkInt" -> result.success(Build.VERSION.SDK_INT)
                "openUri" -> {
                    val uriString = call.argument<String>("uri") ?: ""
                    result.success(openUri(uriString))
                }
                "shareUri" -> {
                    val uriString = call.argument<String>("uri") ?: ""
                    result.success(shareUri(uriString))
                }
                // A tree walk and a provider delete can be slow on a cloud
                // provider: keep them off the platform thread.
                "deleteInTree" -> {
                    val displayName = call.argument<String>("displayName") ?: ""
                    runInBackground(result) { deleteInTree(displayName) }
                }
                "deleteUri" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    runInBackground(result) { deleteUri(Uri.parse(uri)) }
                }
                "updateQueueWidget" -> {
                    val status = call.argument<String>("status") ?: ""
                    val percent = call.argument<Int>("percent") ?: 0
                    val active = call.argument<Boolean>("active") ?: false
                    TalosQueueWidgetProvider.saveAndRefresh(
                        context, status, percent, active,
                    )
                    result.success(true)
                }
                "setPlayerPip" -> {
                    TalosPipState.enabled = call.argument<Boolean>("enabled") ?: false
                    val aspect = call.argument<Double>("aspectRatio")
                    if (aspect != null && aspect > 0) {
                        TalosPipState.aspectRatio = aspect
                    }
                    result.success(true)
                }
                "enterPlayerPip" -> {
                    var entered = false
                    val act = hostActivity
                    if (act != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        try {
                            val aspect = TalosPipState.aspectRatio.coerceIn(0.42, 2.39)
                            val params = android.app.PictureInPictureParams.Builder()
                                .setAspectRatio(
                                    android.util.Rational(
                                        (aspect * 100).toInt().coerceAtLeast(1), 100,
                                    ),
                                )
                                .build()
                            entered = act.enterPictureInPictureMode(params)
                        } catch (_: Exception) {
                            entered = false
                        }
                    }
                    result.success(entered)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Copies [uriString] into filesDir/imported and returns the local
     *  path, or "" on any failure. The display name is sanitized to a
     *  plain file name so a hostile provider cannot traverse paths. */
    private fun copyUriToAppFile(uriString: String): String {
        return try {
            val uri = Uri.parse(uriString)
            var name = "imported-file"
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val index = cursor.getColumnIndex(
                    android.provider.OpenableColumns.DISPLAY_NAME,
                )
                if (index >= 0 && cursor.moveToFirst()) {
                    cursor.getString(index)?.let { name = it }
                }
            }
            val safe = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
                .trim('.')
                .ifEmpty { "imported-file" }
            val dir = java.io.File(context.filesDir, "imported")
            dir.mkdirs()
            // Unique per import: two picks with the same display name (or
            // names that sanitize to the same string) must never overwrite
            // a file an earlier task may still be reading.
            val stamp = System.currentTimeMillis().toString(36) +
                "-" + java.util.UUID.randomUUID().toString().take(8)
            val target = java.io.File(dir, "$stamp-$safe")
            context.contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: return ""
            target.absolutePath
        } catch (_: Exception) {
            ""
        }
    }

    /** Releases a persisted tree grant, trying read+write then read only. */
    private fun releaseTreePermission(uri: Uri) {
        val resolver = context.contentResolver
        try {
            resolver.releasePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
            return
        } catch (_: Exception) {
            // Possibly a read-only grant: try that before giving up.
        }
        try {
            resolver.releasePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } catch (_: Exception) {
            // The grant may already be gone.
        }
    }

    /** Delivers a picked document URI to the waiting pickFile caller.
     *  No persistable grant is taken: the caller copies the content into
     *  app storage immediately, so a transient read grant is enough. */
    fun onPickedFile(uri: Uri?) {
        val pending = pendingResult
        pendingResult = null
        mainHandler.post { pending?.success(uri?.toString()) }
    }

    /** Persist the URI grant and store it for future use. */
    fun onPickedTree(treeUri: Uri?) {
        val pending = pendingResult
        pendingResult = null
        mainHandler.post { pending?.success(treeUri?.toString()) }
        // A late result from an older picker must not replace a newer choice.
        if (treeUri == null || pending == null) return
        // Releasing the previous grant keeps us under Android's per-app
        // persisted grant limit.
        val previous = treeUriString
        if (!previous.isNullOrEmpty() && previous != treeUri.toString()) {
            releaseTreePermission(Uri.parse(previous))
        }
        try {
            context.contentResolver.takePersistableUriPermission(
                treeUri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        } catch (_: SecurityException) {
            // The picker already granted persistable access for the returned URI.
        }
        treeUriString = treeUri.toString()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_TREE, treeUriString)
            .apply()
    }

    private fun talosDir(tree: DocumentFile): DocumentFile? {
        if (tree.name.equals("Talos", ignoreCase = true)) return tree
        return try {
            val found = tree.findFile("Talos")
            when {
                found == null -> tree.createDirectory("Talos")
                found.isDirectory -> found
                else -> null
            }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * Android 7+ forbids handing file:// URIs to another app, so plain paths
     * are exposed through the declared FileProvider instead.
     */
    private fun contentUri(uri: Uri): Uri {
        if (uri.scheme == "content") return uri
        // Callers pass both file:// URIs and bare paths ("/storage/..."),
        // whose parsed scheme is empty.
        val path = if (uri.scheme == "file") uri.path else uri.toString()
        if (path.isNullOrEmpty()) return uri
        return try {
            FileProvider.getUriForFile(context, "${context.packageName}.fileProvider", File(path))
        } catch (_: Exception) {
            uri
        }
    }

    /** Open a content or file URI with the app's default handler. */
    private fun openUri(uriString: String): Boolean {
        return try {
            val uri = contentUri(Uri.parse(uriString))
            val mime = context.contentResolver.getType(uri) ?: "*/*"
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mime)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val target = hostActivity
            if (target != null) {
                target.startActivity(intent)
            } else {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    /** Share a content or file URI through the Android share sheet. */
    private fun shareUri(uriString: String): Boolean {
        return try {
            val uri = contentUri(Uri.parse(uriString))
            val mime = context.contentResolver.getType(uri) ?: "*/*"
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mime
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(intent, null)
            val target = hostActivity
            if (target != null) {
                target.startActivity(chooser)
            } else {
                chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(chooser)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    /** Pick a unique sibling name that does not collide in the tree. */
    private fun uniqueTreeFileName(target: DocumentFile, displayName: String): String {
        if (target.findFile(displayName) == null) return displayName
        val dot = displayName.lastIndexOf('.')
        val base = if (dot >= 0) displayName.substring(0, dot) else displayName
        val ext = if (dot >= 0) displayName.substring(dot) else ""
        for (i in 1..9999) {
            val candidate = "$base($i)$ext"
            if (target.findFile(candidate) == null) return candidate
        }
        return displayName
    }

    /**
     * A file name is a single path segment: separators and dot-dot would
     * escape the target folder on the legacy path and confuse providers.
     */
    private fun safeDisplayName(name: String): String {
        val cleaned = name.replace('/', '_').replace('\\', '_').trim()
        return if (cleaned.isEmpty() || cleaned == "." || cleaned == "..") "download" else cleaned
    }

    private fun copyToTree(localPath: String, displayName: String): String? {
        val source = File(localPath)
        if (!source.exists()) return null
        val tree = treeUriString?.let { Uri.parse(it) }?.let { DocumentFile.fromTreeUri(context, it) } ?: return null
        val target = talosDir(tree) ?: return null
        if (!target.canWrite()) return null
        val uniqueName = uniqueTreeFileName(target, safeDisplayName(displayName))
        val created = try {
            target.createFile(mimeFor(uniqueName), uniqueName)
        } catch (_: Exception) {
            // A revoked grant or a misbehaving provider throws here.
            null
        } ?: return null
        try {
            source.inputStream().use { input ->
                val output = context.contentResolver.openOutputStream(created.uri)
                    ?: throw java.io.IOException("Cannot open output stream")
                output.use { input.copyTo(it) }
            }
        } catch (e: Exception) {
            try {
                created.delete()
            } catch (_: Exception) {
                // Cleanup is best effort.
            }
            return null
        }
        return created.uri.toString()
    }

    /**
     * Write a local file into the public Downloads/Talos folder.
     *
     * API 29+ uses a MediaStore insert into the Downloads collection, so no
     * storage permission is needed at all. API 24-28 falls back to a direct
     * file write into /storage/emulated/0/Download/Talos, which requires
     * WRITE_EXTERNAL_STORAGE (covered by the first-launch prompt). Never
     * overwrites; a "name(N).ext" sibling is chosen when the name exists.
     */
    private fun saveToDownloads(localPath: String, displayName: String): String? {
        val file = File(localPath)
        if (!file.exists()) return null
        val name = safeDisplayName(displayName)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveViaMediaStore(file, name)
        } else {
            saveViaLegacyPath(file, name)?.absolutePath
        }
    }

    private fun saveViaLegacyPath(file: File, displayName: String): File? {
        return try {
            val dir = File(File(Environment.getExternalStorageDirectory(), "Download"), "Talos")
            if (!dir.exists() && !dir.mkdirs()) return null
            val dot = displayName.lastIndexOf('.')
            val base = if (dot >= 0) displayName.substring(0, dot) else displayName
            val ext = if (dot >= 0) displayName.substring(dot) else ""
            var target = File(dir, displayName)
            var i = 1
            while (target.exists() && i < 10000) {
                target = File(dir, "$base($i)$ext")
                i++
            }
            file.inputStream().use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            }
            // API 24-28 has no MediaStore insert: scan so gallery and file
            // apps see the file immediately.
            try {
                MediaScannerConnection.scanFile(
                    context,
                    arrayOf(target.absolutePath),
                    null,
                    null,
                )
            } catch (_: Exception) {
                // Scanning is best effort; the file is already written.
            }
            target
        } catch (_: Exception) {
            null
        }
    }

    private fun saveViaMediaStore(file: File, displayName: String): String? {
        val resolver = context.contentResolver
        val name = uniqueMediaStoreName(resolver, displayName)
        val values = ContentValues().apply {
            put(MediaStore.Downloads.RELATIVE_PATH, "Download/Talos")
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, mimeFor(name))
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = try {
            resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
        } catch (_: Exception) {
            null
        } ?: return null
        return try {
            resolver.openOutputStream(uri)?.use { output ->
                file.inputStream().use { input -> input.copyTo(output) }
            } ?: throw java.io.IOException("could not open output stream")
            val done = ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }
            if (resolver.update(uri, done, null, null) <= 0) {
                // The row would stay pending and invisible: drop it and
                // report failure instead of a phantom success.
                try {
                    resolver.delete(uri, null, null)
                } catch (_: Exception) {
                    // Best effort cleanup.
                }
                return null
            }
            uri.toString()
        } catch (_: Exception) {
            try {
                resolver.delete(uri, null, null)
            } catch (_: Exception) {
                // Best effort cleanup.
            }
            null
        }
    }

    private fun uniqueMediaStoreName(resolver: ContentResolver, displayName: String): String {
        if (!mediaStoreNameExists(resolver, displayName)) return displayName
        val dot = displayName.lastIndexOf('.')
        val base = if (dot >= 0) displayName.substring(0, dot) else displayName
        val ext = if (dot >= 0) displayName.substring(dot) else ""
        for (i in 1..9999) {
            val candidate = "$base($i)$ext"
            if (!mediaStoreNameExists(resolver, candidate)) return candidate
        }
        return displayName
    }

    private fun mediaStoreNameExists(resolver: ContentResolver, displayName: String): Boolean {
        return try {
            resolver.query(
                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                arrayOf(MediaStore.Downloads._ID),
                "${MediaStore.Downloads.DISPLAY_NAME} = ? AND ${MediaStore.Downloads.RELATIVE_PATH} LIKE ?",
                arrayOf(displayName, "Download/Talos/%"),
                null,
            ).use { cursor -> cursor != null && cursor.count > 0 }
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Ask for the runtime permissions Talos actually uses in one first-launch
     * dialog: notifications on API 33+, and write access to the legacy public
     * Downloads path on API 24-28. MediaStore and SAF writes need no
     * permission, so no media read permission is requested.
     */
    private fun requestFirstLaunchPermissions(): String {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY_PROMPTED, false)) return "skipped"
        val sdk = Build.VERSION.SDK_INT
        val needed = mutableListOf<String>()
        fun addIfMissing(permission: String) {
            if (context.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
                needed.add(permission)
            }
        }
        if (sdk >= 33) {
            addIfMissing(Manifest.permission.POST_NOTIFICATIONS)
        } else if (sdk <= 28) {
            addIfMissing(Manifest.permission.WRITE_EXTERNAL_STORAGE)
        }
        val activity = hostActivity
        if (needed.isNotEmpty() && activity != null) {
            mainHandler.post {
                try {
                    activity.requestPermissions(needed.toTypedArray(), REQUEST_FIRST_LAUNCH)
                    prefs.edit().putBoolean(KEY_PROMPTED, true).apply()
                } catch (_: Exception) {
                    // The system dialog is best effort; downloads keep working.
                }
            }
        }
        return "requested"
    }

    private fun deleteInTree(displayName: String): Boolean {
        val tree = treeUriString?.let { Uri.parse(it) }?.let { DocumentFile.fromTreeUri(context, it) } ?: return false
        val target = talosDir(tree) ?: return false
        val file = target.findFile(displayName) ?: return false
        return try {
            file.delete()
        } catch (_: Exception) {
            false
        }
    }

    private fun permissionStatus(): Map<String, Boolean> {
        val sdk = Build.VERSION.SDK_INT
        val result = mutableMapOf<String, Boolean>()
        fun granted(permission: String): Boolean =
            context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
        result["notifications"] = sdk < 33 || granted(Manifest.permission.POST_NOTIFICATIONS)
        // API 29+ writes through MediaStore or a SAF grant and needs no
        // storage permission at all; only the legacy path on 24-28 does.
        result["storage"] =
            sdk >= 29 || granted(Manifest.permission.WRITE_EXTERNAL_STORAGE)
        return result
    }

    private fun openAppSettings(): Boolean {
        return try {
            val intent = Intent(
                android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${context.packageName}"),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun freeSpaceMb(path: String?): Long {
        return try {
            // Measure the volume that will receive the file. SAF content URIs
            // cannot be measured, so those fall back to app storage.
            val target = if (!path.isNullOrBlank() && !path.startsWith("content://")) File(path) else null
            val dir = target?.takeIf { it.exists() } ?: context.filesDir
            StatFs(dir.path).availableBytes / (1024L * 1024L)
        } catch (_: Exception) {
            -1L
        }
    }

    private fun isCharging(): Boolean {
        return try {
            val intent = context.registerReceiver(
                null,
                IntentFilter(Intent.ACTION_BATTERY_CHANGED),
            ) ?: return false
            intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) != 0
        } catch (_: Exception) {
            false
        }
    }

    private fun isBatteryLow(threshold: Int): Boolean {
        return try {
            // ACTION_BATTERY_CHANGED is a sticky broadcast, so a null receiver
            // returns the current battery state without a runtime permission.
            val intent = context.registerReceiver(
                null,
                IntentFilter(Intent.ACTION_BATTERY_CHANGED),
            ) ?: return false
            val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
            val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
            if (level < 0 || scale <= 0) return false
            if (intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) != 0) return false
            level * 100 / scale < threshold
        } catch (_: Exception) {
            false
        }
    }

    private fun isOnWifi(): Boolean {
        val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return false
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val network = manager.activeNetwork ?: return false
                val caps = manager.getNetworkCapabilities(network) ?: return false
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            } else {
                @Suppress("DEPRECATION")
                val info = manager.activeNetworkInfo
                info != null && info.isConnected &&
                    info.type == ConnectivityManager.TYPE_WIFI
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun deleteUri(uri: Uri): Boolean {
        return try {
            // MediaStore downloads are not SAF documents. Deleting them with
            // DocumentsContract silently fails on API 29+, which is the
            // default save path, so use ContentResolver.delete for that
            // authority and keep DocumentsContract for real SAF trees.
            if (uri.authority == MediaStore.AUTHORITY) {
                context.contentResolver.delete(uri, null, null) > 0
            } else {
                DocumentsContract.deleteDocument(context.contentResolver, uri) ?: false
            }
        } catch (_: Exception) {
            false
        }
    }
}
