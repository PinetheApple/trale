package io.github.pinetheapple.pinetrale

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZonedDateTime

/** The reminder to weigh in, on the days and at the time the app saved. */
internal object Reminder {
    private const val SNOOZE_MS = 60 * 60 * 1000L

    /** Takes over the settings and texts in [plan]. */
    fun save(context: Context, plan: JSONObject) {
        val store = SystemStore(context)
        store.write(SystemStore.REMINDER, plan)
        if (!plan.getBoolean("isEnabled")) {
            store.write(SystemStore.SNOOZED, null)
        }
        // Today's weight is in, so the reminder has nothing left to ask for.
        if (isLoggedToday(plan) || !plan.getBoolean("isEnabled")) {
            ReminderNotification.cancelReminder(context)
        }
        schedule(context)
    }

    /** Arms the next reminder; alarms are gone after a restart. */
    fun schedule(context: Context) {
        val store = SystemStore(context)
        val next = store.read(SystemStore.REMINDER)?.let { nextTime(it, ZonedDateTime.now()) }
        setAlarm(context, ReminderReceiver.FIRE, next?.toInstant()?.toEpochMilli())
        setAlarm(context, ReminderReceiver.FIRE_AGAIN, store.read(SystemStore.SNOOZED)?.getLong("at"))
    }

    fun snooze(context: Context) {
        ReminderNotification.cancel(context)
        val at = System.currentTimeMillis() + SNOOZE_MS
        SystemStore(context).write(SystemStore.SNOOZED, JSONObject().put("at", at))
        schedule(context)
    }

    fun fire(context: Context) {
        SystemStore(context).write(SystemStore.SNOOZED, null)
        show(context, isSilent = false)
        schedule(context)
    }

    /**
     * Shows the reminder, unless the day has an entry.
     *
     * An open question comes again instead: it holds a weight that is typed.
     */
    private fun show(context: Context, isSilent: Boolean): Boolean {
        if (!isSilent && ReminderNotification.askAgain(context, isSilent = false)) {
            return true
        }
        val plan = SystemStore(context).read(SystemStore.REMINDER)
        if (plan == null || isLoggedToday(plan)) {
            return false
        }
        ReminderNotification.remind(context, plan, isSilent)
        return true
    }

    /** Puts the reminder in place of an answer that was taken back. */
    fun remindAgain(context: Context) {
        if (!show(context, isSilent = true)) {
            ReminderNotification.cancel(context)
        }
    }

    private fun isLoggedToday(plan: JSONObject) =
        plan.text("loggedDay") == LocalDate.now().toString()

    private fun nextTime(plan: JSONObject, now: ZonedDateTime): ZonedDateTime? {
        if (!plan.getBoolean("isEnabled")) {
            return null
        }
        val days = plan.getJSONArray("days").let { days -> List(days.length(), days::getInt) }
        val time = LocalTime.of(plan.getInt("hour"), plan.getInt("minute"))
        val pausedUntil = plan.text("pausedUntil")?.let(LocalDate::parse)
        val first = maxOf(now.toLocalDate(), pausedUntil ?: LocalDate.MIN)
        // The last one is the first weekday again, where today is over.
        return (0L..7L)
            .map(first::plusDays)
            .filter { it.dayOfWeek.value in days && it.toString() != plan.text("loggedDay") }
            .map { it.atTime(time).atZone(now.zone) }
            .firstOrNull { it.isAfter(now) }
    }

    private fun setAlarm(context: Context, action: String, at: Long?) {
        val intent = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, ReminderReceiver::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarms = context.getSystemService(AlarmManager::class.java)
        when {
            at == null -> alarms.cancel(intent)
            canBeExact(alarms) ->
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
            else -> alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }
}

internal fun canBeExact(alarms: AlarmManager) =
    Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()

/** Handles the alarms of the reminder and its buttons that need no diary. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            FIRE, FIRE_AGAIN -> {
                Reminder.fire(context)
                // A reply can be left from a time the process was ended.
                val app = context.applicationContext
                keepRunning { done -> DiaryOwner.resume(app, done) }
            }
            SNOOZE -> Reminder.snooze(context)
            DISMISSED -> SystemStore(context).write(SystemStore.SHOWN, null)
        }
    }

    companion object {
        const val FIRE = "fire"
        const val FIRE_AGAIN = "fireAgain"
        const val SNOOZE = "snooze"
        const val DISMISSED = "dismissed"
    }
}

/** Puts a weight typed or a button tapped in the notification into the queue. */
class ReplyReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val reply = JSONObject(intent.getStringExtra(ReminderNotification.REPLY)!!)
        ReminderNotification.typedText(intent)?.let { reply.put("text", it) }
        reply.put("at", System.currentTimeMillis())
        SystemStore(context).addReply(reply)
        val app = context.applicationContext
        keepRunning { done -> DiaryOwner.handleReplies(app, done) }
    }
}

/** Brings back what Android forgets, and follows a changed clock. */
class SystemEventReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Reminder.schedule(context)
        Widgets.updateAll(context)
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            ReminderNotification.askAgain(context, isSilent = true)
        }
        val app = context.applicationContext
        keepRunning { done -> DiaryOwner.resume(app, done) }
    }
}
