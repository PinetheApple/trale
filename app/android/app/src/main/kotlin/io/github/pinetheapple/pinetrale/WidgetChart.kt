package io.github.pinetheapple.pinetrale

import android.content.res.Resources
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.util.SizeF
import android.view.View
import org.json.JSONObject
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** The trend and the readings up to [end], and the ruler they end at; sizes in dp. */
internal class WidgetChart(
    values: JSONObject,
    end: LocalDate,
    private val size: SizeF,
    private val resources: Resources,
) {
    private val trend: List<Float>
    private val readings: List<Pair<Int, Float>>
    private val low: Float
    private val high: Float

    init {
        val all = values.getJSONArray("trend").let { a -> List(a.length()) { a.getDouble(it).toFloat() } }
        val start = LocalDate.parse(values.getString("start"))
        val last = ChronoUnit.DAYS.between(start, end).toInt().coerceIn(0, all.size - 1)
        val first = max(0, last - values.getInt("shownDays"))
        trend = all.subList(first, last + 1)
        readings = values.getJSONArray("readings").let { a -> List(a.length(), a::getJSONArray) }
            .map { it.getInt(0) - first to it.getDouble(1).toFloat() }
            .filter { it.first in trend.indices }
        val weights = trend + readings.map { it.second }
        val middle = (weights.min() + weights.max()) / 2
        val span = max(
            values.getDouble("minSpan").toFloat(),
            (weights.max() - weights.min()) * HEADROOM,
        )
        low = middle - span / 2
        high = middle + span / 2
    }

    private val plotWidth = size.width - RULER_WIDTH
    private val plotHeight = size.height - BOTTOM

    private fun x(day: Int) = plotWidth * day / max(1, trend.size - 1)

    private fun y(weight: Float) = plotHeight * (high - weight) / (high - low)

    fun draw(colors: Map<String, Int>): Bitmap {
        val density = resources.displayMetrics.density
        val bitmap = Bitmap.createBitmap(
            max(1, (size.width * density).roundToInt()),
            max(1, (size.height * density).roundToInt()),
            Bitmap.Config.ARGB_8888,
        )
        val canvas = Canvas(bitmap)
        canvas.scale(density, density)
        if (resources.configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL) {
            canvas.scale(-1f, 1f, size.width / 2, 0f)
        }
        drawRuler(canvas, colors)
        drawReadings(canvas, colors)
        drawTrend(canvas, colors)
        return bitmap
    }

    private fun drawRuler(canvas: Canvas, colors: Map<String, Int>) {
        canvas.drawRect(plotWidth, 0f, size.width, plotHeight, fill(colors.getValue(WidgetLook.RAISED)))
        val step = STEPS.first { (high - low) / it <= MAX_TICKS || it == STEPS.last() }
        val paint = line(colors.getValue(WidgetLook.TICK), TICK_WIDTH)
        for (tick in (low / step).toInt() + 1..(high / step).toInt()) {
            val length = if (tick % 2 == 0) MAJOR_TICK else MINOR_TICK
            canvas.drawLine(plotWidth, y(tick * step), plotWidth + length, y(tick * step), paint)
        }
    }

    private fun drawReadings(canvas: Canvas, colors: Map<String, Int>) {
        val paint = fill(colors.getValue(WidgetLook.TICK)).apply { alpha = READING_ALPHA }
        readings.forEach { (day, weight) ->
            canvas.drawCircle(x(day), y(weight), READING_RADIUS, paint)
        }
    }

    private fun drawTrend(canvas: Canvas, colors: Map<String, Int>) {
        val accent = colors.getValue(WidgetLook.ACCENT)
        val points = trend.mapIndexed { day, weight -> PointF(x(day), y(weight)) }
        val end = points.last()
        canvas.drawPath(curve(points), line(accent, TREND_WIDTH))
        canvas.drawLine(end.x, end.y, size.width - NEEDLE_INSET, end.y, line(accent, NEEDLE_WIDTH))
        canvas.drawCircle(end.x, end.y, END_RADIUS + END_RING, fill(colors.getValue(WidgetLook.BACKGROUND)))
        canvas.drawCircle(end.x, end.y, END_RADIUS, fill(accent))
    }

    /** Round between the days, as in the app. */
    private fun curve(points: List<PointF>) = Path().apply {
        moveTo(points.first().x, points.first().y)
        for (i in 0 until points.size - 1) {
            val before = points[max(0, i - 1)]
            val from = points[i]
            val to = points[i + 1]
            val after = points[min(points.size - 1, i + 2)]
            cubicTo(
                from.x + (to.x - before.x) / 6, from.y + (to.y - before.y) / 6,
                to.x - (after.x - from.x) / 6, to.y - (after.y - from.y) / 6,
                to.x, to.y,
            )
        }
    }

    private fun fill(color: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }

    private fun line(color: Int, width: Float) = fill(color).apply {
        style = Paint.Style.STROKE
        strokeWidth = width
        strokeCap = Paint.Cap.ROUND
    }

    private companion object {
        const val RULER_WIDTH = 40f
        const val BOTTOM = 14f
        const val HEADROOM = 1.2f
        const val MAX_TICKS = 12
        val STEPS = listOf(0.1f, 0.2f, 0.5f, 1f, 2f, 5f, 10f, 20f)
        const val MAJOR_TICK = 22f
        const val MINOR_TICK = 14f
        const val TICK_WIDTH = 1f
        const val READING_RADIUS = 2f
        const val READING_ALPHA = 158
        const val TREND_WIDTH = 3f
        const val NEEDLE_WIDTH = 2.5f
        const val NEEDLE_INSET = 3f
        const val END_RADIUS = 5f
        const val END_RING = 2.5f
    }
}
