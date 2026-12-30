package io.github.pinetheapple.pinetrale

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.time.LocalDate

/** Builds what the widgets show today from what the app saved. */
internal class WidgetViews(private val context: Context, private val showsHidden: Boolean) {
    private val data = SystemStore(context).read(SystemStore.WIDGETS)
    private val look = WidgetLook(context, SystemStore(context).read(SystemStore.WIDGET_LOOK))

    /** What the app worked out for today, or the last day it did. */
    private val day: JSONObject? = data?.optJSONArray("days")?.objects()?.let { days ->
        val today = LocalDate.now().toString()
        days.lastOrNull { it.getString("day") <= today } ?: days.firstOrNull()
    }

    fun of(options: Bundle): RemoteViews {
        val size = SizeF(
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH).toFloat(),
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT).toFloat(),
        )
        val views = when {
            data == null || day == null -> prompt()
            data.getBoolean("isHidden") && !showsHidden -> hidden(data, size)
            size.height < TALL_DP -> number(R.layout.widget_small, day)
            size.width < WIDE_DP ->
                number(R.layout.widget_medium, day, hasDetail = size.height >= DETAIL_DP)
            else -> chart(data, day, size)
        }
        look.color(views, R.id.background, IMAGE, WidgetLook.BACKGROUND)
        return views
    }

    /** Asks for the first entry, or for one more where there is no number to show. */
    private fun prompt() = RemoteViews(context.packageName, R.layout.widget_prompt).apply {
        val text = data?.getString("prompt") ?: context.getString(R.string.widget_first_entry)
        setTextViewText(R.id.prompt, text)
        look.color(this, R.id.prompt, TEXT, WidgetLook.TEXT)
        look.color(this, R.id.plus, IMAGE, WidgetLook.TEXT)
        setOnClickPendingIntent(R.id.root, open(log = true))
    }

    private fun hidden(data: JSONObject, size: SizeF) =
        RemoteViews(context.packageName, R.layout.widget_hidden).apply {
            setTextViewText(R.id.label, data.getString("trend"))
            setTextViewText(R.id.detail, data.getString("tapToShow"))
            look.color(this, R.id.label, TEXT, WidgetLook.SECONDARY)
            look.color(this, R.id.detail, TEXT, WidgetLook.SECONDARY)
            look.color(this, R.id.eye, IMAGE, WidgetLook.ACCENT)
            setOnClickPendingIntent(
                R.id.root,
                WidgetReceiver.intent(context, WidgetReceiver.REVEAL),
            )
            if (size.height < DETAIL_DP) {
                setViewVisibility(R.id.log, View.GONE)
            } else {
                logButton(this, data)
            }
        }

    private fun number(layout: Int, day: JSONObject, hasDetail: Boolean = false) =
        RemoteViews(context.packageName, layout).apply {
            setTextViewText(R.id.label, day.getString("label"))
            setTextViewText(R.id.number, day.getString("value"))
            setContentDescription(R.id.number, day.getString("spoken"))
            look.color(this, R.id.label, TEXT, WidgetLook.SECONDARY)
            look.color(this, R.id.number, TEXT, WidgetLook.TEXT)
            setOnClickPendingIntent(R.id.root, open(log = false))
            if (layout == R.layout.widget_small) {
                return@apply
            }
            if (layout == R.layout.widget_medium) {
                val detail = if (hasDetail) day.text("detail") else null
                setTextViewText(R.id.detail, detail)
                setViewVisibility(R.id.detail, if (detail == null) View.GONE else View.VISIBLE)
                look.color(this, R.id.detail, TEXT, WidgetLook.SECONDARY)
            }
            logButton(this, data!!)
        }

    private fun logButton(views: RemoteViews, data: JSONObject) = with(views) {
        setTextViewText(R.id.log_text, data.getString("log"))
        look.color(this, R.id.log_background, IMAGE, WidgetLook.ACCENT)
        look.color(this, R.id.log_text, TEXT, WidgetLook.ON_ACCENT)
        look.color(this, R.id.log_plus, IMAGE, WidgetLook.ON_ACCENT)
        setContentDescription(R.id.log, data.getString("logWeight"))
        setOnClickPendingIntent(R.id.log, open(log = true))
    }

    private fun chart(data: JSONObject, day: JSONObject, size: SizeF) =
        number(R.layout.widget_large, day).apply {
            val values = data.optJSONObject("chart")
            val end = day.text("chartEnd")
            if (values == null || end == null) {
                setViewVisibility(R.id.chart, View.INVISIBLE)
                return@apply
            }
            setViewVisibility(R.id.chart, View.VISIBLE)
            val chart = WidgetChart(
                values,
                LocalDate.parse(end),
                SizeF(size.width, size.height - CHART_TOP_DP),
                context.resources,
            )
            look.image(this, R.id.chart) { Icon.createWithBitmap(chart.draw(it)) }
        }

    private fun open(log: Boolean) = PendingIntent.getActivity(
        context,
        0,
        MainActivity.intent(context, log),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private companion object {
        const val TEXT = "setTextColor"
        const val IMAGE = "setColorFilter"

        /** From this height on there is room for the button below the number. */
        const val TALL_DP = 155f

        /** From this height on there is room for a line above the button. */
        const val DETAIL_DP = 176f

        /** From this width on there is room for the chart. */
        const val WIDE_DP = 230f

        /** Height of what is above the chart. */
        const val CHART_TOP_DP = 88f
    }
}

/** The colours of the app, light, dark or as the phone is. */
internal class WidgetLook(private val context: Context, look: JSONObject?) {
    private val light = colors(look?.getJSONObject("light"), defaultLight)
    private val dark = colors(look?.getJSONObject("dark"), defaultDark)
    private val mode = look?.getString("mode") ?: SYSTEM

    private val isDark = when (mode) {
        SYSTEM -> context.resources.configuration.isNight
        else -> mode == DARK
    }

    /** Whether the home screen can switch the colours on its own. */
    private val switches = mode == SYSTEM && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S

    fun color(views: RemoteViews, id: Int, method: String, role: String) {
        if (switches) {
            views.setColorInt(id, method, light.getValue(role), dark.getValue(role))
        } else {
            views.setInt(id, method, (if (isDark) dark else light).getValue(role))
        }
    }

    fun image(views: RemoteViews, id: Int, draw: (Map<String, Int>) -> Icon) {
        if (switches) {
            views.setIcon(id, "setImageIcon", draw(light), draw(dark))
        } else {
            views.setImageViewIcon(id, draw(if (isDark) dark else light))
        }
    }

    private fun colors(json: JSONObject?, defaults: Map<String, Int>) =
        if (json == null) defaults else defaults.mapValues { json.getLong(it.key).toInt() }

    private fun resourceColors(isNight: Boolean): Map<String, Int> {
        val configuration = Configuration(context.resources.configuration)
        configuration.uiMode =
            if (isNight) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
        val resources = context.createConfigurationContext(configuration)
        return roles.mapValues { resources.getColor(it.value) }
    }

    private val defaultLight get() = resourceColors(isNight = false)
    private val defaultDark get() = resourceColors(isNight = true)

    companion object {
        const val BACKGROUND = "background"
        const val RAISED = "raised"
        const val TEXT = "text"
        const val SECONDARY = "secondary"
        const val ACCENT = "accent"
        const val ON_ACCENT = "onAccent"
        const val TICK = "tick"

        /** The accent on a light background. */
        fun accent(context: Context): Int =
            WidgetLook(context, SystemStore(context).read(SystemStore.WIDGET_LOOK))
                .light.getValue(ACCENT)

        private const val SYSTEM = "system"
        private const val DARK = "dark"

        private val roles = mapOf(
            BACKGROUND to R.color.widget_background,
            RAISED to R.color.widget_raised,
            TEXT to R.color.widget_text,
            SECONDARY to R.color.widget_secondary,
            ACCENT to R.color.widget_accent,
            ON_ACCENT to R.color.widget_on_accent,
            TICK to R.color.widget_tick,
        )
    }
}

private val Configuration.isNight
    get() = uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
