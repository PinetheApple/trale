package io.github.pinetheapple.pinetrale

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    private var system: SystemChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android also starts it again with the intent of long ago.
        val isFromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !isFromHistory) {
            openLogFor(intent)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        system = SystemChannel(applicationContext, flutterEngine.dartExecutor.binaryMessenger).also {
            DiaryOwner.attachApp(it.channel)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        system?.let { DiaryOwner.detachApp(applicationContext, it.channel) }
        system = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        openLogFor(intent)
    }

    private fun openLogFor(intent: Intent) {
        if (intent.action == ACTION_LOG) {
            system?.requestLog()
        }
    }

    companion object {
        private const val ACTION_LOG = "io.github.pinetheapple.pinetrale.LOG"

        /** Opens the app, with the log sheet if [log]. */
        fun intent(context: Context, log: Boolean): Intent =
            Intent(context, MainActivity::class.java)
                .setAction(if (log) ACTION_LOG else Intent.ACTION_MAIN)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
}
