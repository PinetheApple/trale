package io.github.pinetheapple.pinetrale

import android.content.Context
import android.text.format.DateFormat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/** Connects the Dart code to the reminder, its replies and the widgets. */
internal class SystemChannel(private val context: Context, messenger: BinaryMessenger) {
    val channel = MethodChannel(messenger, "pinetrale/system")
    private val store = SystemStore(context)

    /** Whether the log sheet is to be opened, until the app takes it. */
    private var isLogRequested = false

    init {
        channel.setMethodCallHandler(::handle)
    }

    fun requestLog() {
        isLogRequested = true
        channel.invokeMethod(OPEN_LOG, null)
    }

    private fun takeLogRequest(): Boolean = isLogRequested.also { isLogRequested = false }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "waitForDiary") {
            DiaryOwner.whenFree { result.success(null) }
            return
        }
        when (val answer = answer(call)) {
            null -> result.notImplemented()
            // Dart has no such value.
            is Unit -> result.success(null)
            else -> result.success(answer)
        }
    }

    /** Null for a method there is not. */
    private fun answer(call: MethodCall): Any? = when (call.method) {
        "replies" -> store.replies.toString()
        "removeReply" -> store.removeReply(call.arguments as String)
        "finishReplies" -> DiaryOwner.finish(context, isForced = call.arguments as Boolean)
        "showAnswer" -> ReminderNotification.answer(context, call.json())
        "clearAnswer" -> ReminderNotification.cancel(context)
        "remindAgain" -> Reminder.remindAgain(context)
        "saveReminder" -> Reminder.save(context, call.json())
        "saveWidgets" -> saveWidgets(SystemStore.WIDGETS, call)
        "saveWidgetLook" -> saveWidgets(SystemStore.WIDGET_LOOK, call)
        "takeLogRequest" -> takeLogRequest()
        "is24Hour" -> DateFormat.is24HourFormat(context)
        else -> null
    }

    private fun saveWidgets(key: String, call: MethodCall) {
        store.write(key, call.json())
        Widgets.updateAll(context)
    }

    private fun MethodCall.json() = JSONObject(arguments as String)

    companion object {
        const val HANDLE_REPLIES = "handleReplies"
        const val OPEN_LOG = "openLog"
    }
}
