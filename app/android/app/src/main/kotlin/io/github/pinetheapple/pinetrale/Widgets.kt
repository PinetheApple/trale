package io.github.pinetheapple.pinetrale

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import java.time.LocalDate
import java.time.ZoneId

/** The trend on the home screen; the app saves what it shows for some days ahead. */
abstract class TrendWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        Widgets.update(context, manager, ids)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = Widgets.update(context, manager, intArrayOf(id))
}

/** Offered at 2 by 1 cells. */
class SmallTrendWidget : TrendWidget()

/** Offered at 2 by 2 cells. */
class MediumTrendWidget : TrendWidget()

/** Offered at 4 by 2 cells. */
class LargeTrendWidget : TrendWidget()

/** Updates the widgets. */
internal object Widgets {
    private val providers = listOf(
        SmallTrendWidget::class.java,
        MediumTrendWidget::class.java,
        LargeTrendWidget::class.java,
    )

    fun updateAll(context: Context, showsHidden: Boolean = false) {
        val manager = AppWidgetManager.getInstance(context)
        providers.forEach {
            val ids = manager.getAppWidgetIds(ComponentName(context, it))
            update(context, manager, ids, showsHidden)
        }
    }

    fun update(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray,
        showsHidden: Boolean = false,
    ) {
        if (ids.isEmpty()) {
            return
        }
        val views = WidgetViews(context, showsHidden)
        ids.forEach { manager.updateAppWidget(it, views.of(manager.getAppWidgetOptions(it))) }
        updateAtMidnight(context)
    }

    /** The numbers are those of a day, so the next one needs its own. */
    private fun updateAtMidnight(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val midnight = LocalDate.now().plusDays(1)
            .atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
        val intent = WidgetReceiver.intent(context, WidgetReceiver.NEW_DAY)
        // Not waking the phone: nobody sees them while it sleeps.
        if (canBeExact(alarms)) {
            alarms.setExact(AlarmManager.RTC, midnight, intent)
        } else {
            alarms.setWindow(AlarmManager.RTC, midnight, WINDOW_MS, intent)
        }
    }

    /** Shortest one Android allows. */
    private const val WINDOW_MS = 10 * 60 * 1000L
}

/** Follows the day, and shows hidden numbers for a moment. */
class WidgetReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != REVEAL) {
            Widgets.updateAll(context)
            return
        }
        val app = context.applicationContext
        Widgets.updateAll(app, showsHidden = true)
        hideLater(app)
        keepRunning { done ->
            Handler(Looper.getMainLooper()).postDelayed({
                Widgets.updateAll(app)
                done()
            }, REVEAL_MS)
        }
    }

    /** In case the process ends before it hides them itself. */
    private fun hideLater(context: Context) = context.getSystemService(AlarmManager::class.java)
        .set(
            AlarmManager.RTC,
            System.currentTimeMillis() + 2 * REVEAL_MS,
            intent(context, HIDE),
        )

    companion object {
        const val REVEAL = "reveal"
        const val HIDE = "hide"
        const val NEW_DAY = "newDay"

        private const val REVEAL_MS = 8_000L

        fun intent(context: Context, action: String): PendingIntent = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, WidgetReceiver::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
