package com.aiusagemonitor.ai_usage_monitor

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

/**
 * 2×2 home-screen widget, one per service (TRD §12). Draws only the display
 * data the Flutter side saved under [providerKey]; holds no session data.
 */
abstract class UsageWidgetProvider : HomeWidgetProvider() {
    abstract val providerKey: String
    abstract val displayName: String

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val raw = widgetData.getString(providerKey, null)
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, build(context, raw))
        }
    }

    private fun build(context: Context, raw: String?): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.usage_widget)
        val data = try {
            if (raw == null) null else JSONObject(raw)
        } catch (_: Exception) {
            null
        }

        v.setTextViewText(R.id.title, data?.optString("title")?.takeIf { it.isNotEmpty() } ?: displayName)

        val open = HomeWidgetLaunchIntent.getActivity(
            context, MainActivity::class.java, Uri.parse("aiusage://open?provider=$providerKey"),
        )
        v.setOnClickPendingIntent(R.id.widget_root, open)
        val refresh = HomeWidgetBackgroundIntent.getBroadcast(
            context, Uri.parse("aiusage://refresh?provider=$providerKey"),
        )
        v.setOnClickPendingIntent(R.id.refresh, refresh)

        val connected = data?.optBoolean("connected", false) ?: false
        val rows = data?.optJSONArray("rows")
        val message = data?.optString("message")?.takeIf { it.isNotEmpty() && it != "null" }

        if (!connected || rows == null || rows.length() == 0) {
            v.setViewVisibility(R.id.rows, View.GONE)
            v.setViewVisibility(R.id.message, View.VISIBLE)
            v.setViewVisibility(R.id.updated, View.GONE)
            v.setTextViewText(R.id.message, message ?: context.getString(R.string.widget_open_app))
            return v
        }

        v.setViewVisibility(R.id.rows, View.VISIBLE)
        v.setViewVisibility(R.id.message, View.GONE)
        v.setViewVisibility(R.id.updated, View.VISIBLE)
        v.setTextViewText(R.id.updated, data.optString("updatedAt"))
        val stale = data.optBoolean("stale", false)
        v.setTextColor(R.id.updated, if (stale) 0xFFFFA62B.toInt() else 0xFF9A9A9A.toInt())

        bindRow(v, rows.optJSONObject(0), Row1)
        if (rows.length() > 1) {
            v.setViewVisibility(R.id.row2, View.VISIBLE)
            bindRow(v, rows.optJSONObject(1), Row2)
        } else {
            v.setViewVisibility(R.id.row2, View.GONE)
        }
        return v
    }

    private class RowIds(
        val label: Int, val pct: Int, val sub: Int,
        val green: Int, val blue: Int, val orange: Int, val red: Int,
    )

    private fun bindRow(v: RemoteViews, row: JSONObject?, ids: RowIds) {
        if (row == null) return
        v.setTextViewText(ids.label, row.optString("label"))
        v.setTextViewText(ids.pct, row.optString("pctText"))
        v.setTextViewText(ids.sub, row.optString("sub"))
        val pct = row.optInt("pct", 0).coerceIn(0, 100)
        // RemoteViews can't recolor a ProgressBar before API 31, so each row
        // has one bar per color and shows the right one.
        val bars = mapOf("green" to ids.green, "blue" to ids.blue, "orange" to ids.orange, "red" to ids.red)
        val color = row.optString("color", "green")
        for ((name, id) in bars) {
            val on = name == color
            v.setViewVisibility(id, if (on) View.VISIBLE else View.GONE)
            if (on) v.setProgressBar(id, 100, pct, false)
        }
    }

    private companion object {
        val Row1 = RowIds(
            R.id.label1, R.id.pct1, R.id.sub1,
            R.id.bar1_green, R.id.bar1_blue, R.id.bar1_orange, R.id.bar1_red,
        )
        val Row2 = RowIds(
            R.id.label2, R.id.pct2, R.id.sub2,
            R.id.bar2_green, R.id.bar2_blue, R.id.bar2_orange, R.id.bar2_red,
        )
    }
}

class ClaudeWidgetProvider : UsageWidgetProvider() {
    override val providerKey = "claude"
    override val displayName = "Claude"
}

class ChatGptWidgetProvider : UsageWidgetProvider() {
    override val providerKey = "chatgpt"
    override val displayName = "ChatGPT"
}
