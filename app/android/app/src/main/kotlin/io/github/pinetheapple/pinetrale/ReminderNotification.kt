package io.github.pinetheapple.pinetrale

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.RemoteInput
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject

/**
 * The notification of the reminder, which turns into the answer to what was
 * typed in it.
 */
internal object ReminderNotification {
    /** What a button stands for, as JSON for the Dart code. */
    const val REPLY = "reply"

    private const val ID = 1
    private const val TAG = "weight"
    private const val CHANNEL = "trale_weight_reminder"
    private const val TYPED = "typed"

    /** Set by the user for the whole phone; not part of the public API. */
    private const val SHOWS_PRIVATE_WHEN_LOCKED = "lock_screen_allow_private_notifications"

    fun typedText(intent: Intent): String? =
        RemoteInput.getResultsFromIntent(intent)?.getCharSequence(TYPED)?.toString()

    fun remind(context: Context, plan: JSONObject, isSilent: Boolean) {
        val snooze = JSONObject().put("label", plan.getString("snooze")).put("isSnooze", true)
        val log = JSONObject().put("label", plan.getString("log")).put("isInput", true)
        // Hiding the text is up to the phone, so where it does not, there is no number.
        val hides = plan.getBoolean("hidesNumbers") && showsAllWhenLocked(context)
        val content = JSONObject()
            .put("title", plan.getString("title"))
            .put("body", plan.getString(if (hides) "plainBody" else "body"))
            .put("isReminder", true)
            .put("actions", JSONArray().put(log).put(snooze))
        show(context, plan, content, isSilent)
    }

    /** Shows what became of a reply. */
    fun answer(context: Context, content: JSONObject, isSilent: Boolean = true) {
        val plan = SystemStore(context).read(SystemStore.REMINDER) ?: return
        show(context, plan, content, isSilent)
    }

    /** Shows the open question again, such as after a restart; false without one. */
    fun askAgain(context: Context, isSilent: Boolean): Boolean {
        val shown = SystemStore(context).read(SystemStore.SHOWN)
        if (shown?.optBoolean("isQuestion") != true) {
            return false
        }
        answer(context, shown, isSilent)
        return true
    }

    fun cancel(context: Context) {
        SystemStore(context).write(SystemStore.SHOWN, null)
        manager(context).cancel(TAG, ID)
    }

    /** Takes back a reminder, but not the answer to a reply. */
    fun cancelReminder(context: Context) {
        val store = SystemStore(context)
        if (store.read(SystemStore.SHOWN)?.optBoolean("isReminder") == true &&
            store.replies.length() == 0
        ) {
            cancel(context)
        }
    }

    private fun manager(context: Context) =
        context.getSystemService(NotificationManager::class.java)

    private fun show(context: Context, plan: JSONObject, content: JSONObject, isSilent: Boolean) {
        val manager = manager(context)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL,
                plan.getString("channel"),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply { description = plan.getString("channelDescription") },
        )
        val notification = builder(context)
            .setContentTitle(content.getString("title"))
            .setContentText(content.getString("body"))
            .setStyle(Notification.BigTextStyle().bigText(content.getString("body")))
            .setContentIntent(open(context))
            .setDeleteIntent(broadcast(context, ReminderReceiver.DISMISSED))
            // A question stays until it is answered.
            .setAutoCancel(!content.optBoolean("isQuestion"))
            .setOnlyAlertOnce(isSilent)
            .setCategory(Notification.CATEGORY_REMINDER)
        content.getJSONArray("actions").objects().forEach {
            notification.addAction(action(context, plan, it))
        }
        if (plan.getBoolean("hidesNumbers")) {
            val isAnswerInSight = !content.optBoolean("isReminder") && showsAllWhenLocked(context)
            notification
                .setVisibility(
                    if (isAnswerInSight) {
                        Notification.VISIBILITY_SECRET
                    } else {
                        Notification.VISIBILITY_PRIVATE
                    },
                )
                .setPublicVersion(
                    builder(context).setContentTitle(plan.getString("hidden")).build(),
                )
        } else {
            notification.setVisibility(Notification.VISIBILITY_PUBLIC)
        }
        SystemStore(context).write(SystemStore.SHOWN, content)
        manager.notify(TAG, ID, notification.build())
    }

    private fun builder(context: Context) =
        Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(WidgetLook.accent(context))

    private fun action(context: Context, plan: JSONObject, action: JSONObject): Notification.Action {
        val isInput = action.optBoolean("isInput")
        val opensApp = isInput && !plan.getBoolean("logsHere")
        val intent = when {
            action.optBoolean("isSnooze") -> broadcast(context, ReminderReceiver.SNOOZE)
            opensApp -> open(context)
            else -> reply(context, action.optJSONObject(REPLY) ?: JSONObject(), isInput)
        }
        val builder = Notification.Action.Builder(null, action.getString("label"), intent)
        if (isInput && !opensApp) {
            builder.addRemoteInput(
                RemoteInput.Builder(TYPED).setLabel(plan.getString("hint")).build(),
            )
        }
        // Only where the lock screen shows the buttons: the shade closes with them.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !action.optBoolean("isSnooze") && !plan.getBoolean("hidesNumbers")
        ) {
            builder.setAuthenticationRequired(true)
        }
        return builder.build()
    }

    private fun open(context: Context) = PendingIntent.getActivity(
        context,
        0,
        MainActivity.intent(context, log = true),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun broadcast(context: Context, action: String) = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, ReminderReceiver::class.java).setAction(action),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun reply(context: Context, reply: JSONObject, isInput: Boolean): PendingIntent {
        val intent = Intent(context, ReplyReceiver::class.java)
            // Extras do not tell two intents apart.
            .setData(Uri.fromParts(REPLY, reply.toString(), null))
            .putExtra(REPLY, reply.toString())
        // Android adds the typed text to the intent.
        val isMutable = isInput && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or when {
            isMutable -> PendingIntent.FLAG_MUTABLE
            isInput -> 0
            else -> PendingIntent.FLAG_IMMUTABLE
        }
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }

    private fun showsAllWhenLocked(context: Context): Boolean {
        if (!context.getSystemService(KeyguardManager::class.java).isDeviceSecure) {
            return true
        }
        return try {
            Settings.Secure.getInt(context.contentResolver, SHOWS_PRIVATE_WHEN_LOCKED, 1) != 0
        } catch (_: SecurityException) {
            true
        }
    }
}
