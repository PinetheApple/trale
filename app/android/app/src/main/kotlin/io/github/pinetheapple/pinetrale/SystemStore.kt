package io.github.pinetheapple.pinetrale

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

/** What the app leaves behind for the time it does not run, as JSON by name. */
internal class SystemStore(context: Context) {
    private val prefs = context.getSharedPreferences("system", Context.MODE_PRIVATE)

    fun read(key: String): JSONObject? = prefs.getString(key, null)?.let(::JSONObject)

    /** Written to disk before it returns: the process can end at any time. */
    fun write(key: String, value: JSONObject?) {
        prefs.edit().putString(key, value?.toString()).commit()
    }

    /** What was typed or tapped in a notification and is still to be stored. */
    val replies: JSONArray
        get() = JSONArray(prefs.getString(REPLIES, "[]"))

    fun addReply(reply: JSONObject) {
        reply.put(REPLY_ID, UUID.randomUUID().toString())
        writeReplies(replies.put(reply))
    }

    fun removeReply(id: String) = writeReplies(
        JSONArray(replies.objects().filter { it.getString(REPLY_ID) != id }),
    )

    private fun writeReplies(replies: JSONArray) {
        prefs.edit().putString(REPLIES, replies.toString()).commit()
    }

    companion object {
        /** Days, time and texts of the reminder to weigh in. */
        const val REMINDER = "reminder"

        /** The notification that shows, and whether it is a reminder or an answer. */
        const val SHOWN = "shown"

        /** When a reminder that was put off comes back. */
        const val SNOOZED = "snoozed"

        /** Numbers and texts of the widgets. */
        const val WIDGETS = "widgets"

        /** Colours of the widgets. */
        const val WIDGET_LOOK = "widgetLook"

        private const val REPLIES = "replies"
        private const val REPLY_ID = "id"
    }
}

internal fun JSONArray.objects(): List<JSONObject> = List(length(), ::getJSONObject)

/** The text called [name], null if it is missing or empty. */
internal fun JSONObject.text(name: String): String? =
    if (isNull(name)) null else optString(name).ifEmpty { null }
