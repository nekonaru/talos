package id.nekonaru.talos

import android.app.Activity
import android.app.PictureInPictureParams
import android.content.Intent
import android.os.Build
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Whether the player screen is currently open, shared with the storage
 * bridge. Only then does pressing Home enter picture-in-picture: the user
 * asked to keep watching, so shrinking the player is a feature, not a
 * surprise for every screen of the app.
 */
object TalosPipState {
    @Volatile var enabled: Boolean = false
    @Volatile var aspectRatio: Double = 16.0 / 9.0
}



class MainActivity : FlutterActivity() {
    private val intentBridge = IntentBridge()
    private val storageBridge by lazy { TalosStorageBridge(applicationContext) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val engine = TalosEngineBridge(application)
        engine.attach(flutterEngine)
        intentBridge.attach(flutterEngine, intent)
        storageBridge.attach(flutterEngine, this)
        // Warm the Python runtime on a background thread so the first probe
        // doesn't pay the cold start cost and the first frame is not blocked.
        Thread {
            try {
                engine.ensureStarted()
            } catch (_: Exception) {
            }
        }.start()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (!TalosPipState.enabled) return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        // PictureInPictureParams rejects aspect ratios outside roughly
        // 1:2.39 to 2.39:1, and some containers report nonsense sizes.
        val aspect = TalosPipState.aspectRatio.coerceIn(0.42, 2.39)
        val params = PictureInPictureParams.Builder()
            .setAspectRatio(Rational((aspect * 100).toInt().coerceAtLeast(1), 100))
            .build()
        try {
            enterPictureInPictureMode(params)
        } catch (_: Exception) {
            // PiP is best effort: the activity simply backgrounds as usual.
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intentBridge.onNewIntent(intent)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == TalosStorageBridge.PICK_FILE) {
            val uri = data?.data
            storageBridge.onPickedFile(
                if (resultCode == Activity.RESULT_OK) uri else null,
            )
            return
        }
        if (requestCode != TalosStorageBridge.PICK_TREE) return
        val uri = data?.data
        if (resultCode == Activity.RESULT_OK && uri != null) {
            storageBridge.onPickedTree(uri)
        } else {
            // The user cancelled or the system refused the pick. Flutter is
            // waiting on pickDownloadsTree(); release it with null.
            storageBridge.onPickedTree(null)
        }
    }
}
