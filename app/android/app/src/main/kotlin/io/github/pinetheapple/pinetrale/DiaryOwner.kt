package io.github.pinetheapple.pinetrale

import android.content.BroadcastReceiver
import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Decides which Flutter engine has the diary open.
 *
 * Its files must never be open in two at once. So replies from a notification
 * wait in [SystemStore], and one engine works through them: that of the app
 * while there is one, or else one without a screen, which the app waits for
 * before it opens the diary. All of this runs on the main thread.
 */
internal object DiaryOwner {
    private const val ENTRYPOINT_LIBRARY = "package:trale/background.dart"
    private const val ENTRYPOINT = "handleRepliesInBackground"

    /** Longest the app waits for the other engine before it ends it. */
    private const val MAX_WAIT_MS = 15_000L

    private val main = Handler(Looper.getMainLooper())
    private var app: MethodChannel? = null
    private var background: FlutterEngine? = null
    private val whenEnded = mutableListOf<() -> Unit>()

    fun attachApp(channel: MethodChannel) {
        app = channel
    }

    fun detachApp(context: Context, channel: MethodChannel) {
        // A new activity can come up before the old one is gone.
        if (app !== channel) {
            return
        }
        app = null
        // Its engine ends with it and may leave replies behind.
        main.post { resume(context) }
    }

    /** Goes on with replies that were left behind. */
    fun resume(context: Context, onDone: () -> Unit = {}) {
        if (SystemStore(context).replies.length() > 0) {
            handleReplies(context, onDone)
        } else {
            onDone()
        }
    }

    /** Runs [action] once no engine without a screen has the diary. */
    fun whenFree(action: () -> Unit) {
        val engine = background ?: return action()
        whenEnded += action
        main.postDelayed({ end(engine) }, MAX_WAIT_MS)
    }

    /** Has the waiting replies stored, then runs [onDone]. */
    fun handleReplies(context: Context, onDone: () -> Unit) {
        val channel = app
        if (channel != null) {
            // An app that is still starting looks for replies once it is ready.
            channel.invokeMethod(SystemChannel.HANDLE_REPLIES, null, Finally(onDone))
            return
        }
        whenEnded += onDone
        if (background == null) {
            background = start(context)
        }
    }

    /** Ends the engine without a screen, unless more replies came in; false then. */
    fun finish(context: Context, isForced: Boolean): Boolean {
        val engine = background ?: return true
        if (!isForced && app == null && SystemStore(context).replies.length() > 0) {
            return false
        }
        // Not before it got its answer.
        main.post { end(engine) }
        return true
    }

    private fun start(context: Context): FlutterEngine {
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(context)
        loader.ensureInitializationComplete(context, null)
        val engine = FlutterEngine(context)
        SystemChannel(context, engine.dartExecutor.binaryMessenger)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                ENTRYPOINT_LIBRARY,
                ENTRYPOINT,
            ),
        )
        return engine
    }

    private fun end(engine: FlutterEngine) {
        if (background !== engine) {
            return
        }
        background = null
        engine.destroy()
        val actions = whenEnded.toList()
        whenEnded.clear()
        actions.forEach { it() }
    }

    private class Finally(private val action: () -> Unit) : MethodChannel.Result {
        override fun success(result: Any?) = action()

        override fun error(code: String, message: String?, details: Any?) = action()

        override fun notImplemented() = action()
    }
}

/** Longest Android lets a receiver work before it counts as hanging. */
private const val MAX_RECEIVER_MS = 9_000L

/** Keeps the process running until [work] calls back, or time is up. */
internal fun BroadcastReceiver.keepRunning(work: (done: () -> Unit) -> Unit) {
    var pending: BroadcastReceiver.PendingResult? = goAsync()
    val done = {
        pending?.finish()
        pending = null
    }
    Handler(Looper.getMainLooper()).postDelayed(done, MAX_RECEIVER_MS)
    work(done)
}
