package com.aiusagemonitor.ai_usage_monitor

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject

/** The Flutter side pings this after every refresh or settings change. */
class StatusNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        try {
            StatusNotification.sync(context)
        } catch (_: Exception) {
            // Never crash the app over a notification.
        }
    }
}

/**
 * Usage kept in the notification shade (PRD F19, off by default). Draws the
 * same display data as the home-screen widgets; holds no session data.
 */
object StatusNotification {
    private const val CHANNEL = "usage_status"
    private const val TAG = "usage_status"
    private const val ID = 1

    private class Service(val key: String, val title: String, val updatedAt: String, val rows: JSONArray)

    fun sync(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(NotificationManager::class.java) ?: return
        val prefs = HomeWidgetPlugin.getData(context)
        val services = if (prefs.getBoolean("status.enabled", false)) load(prefs) else emptyList()
        if (services.isEmpty()) {
            // Switched off, or nothing connected yet.
            nm.cancel(TAG, ID)
            return
        }
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        nm.createNotificationChannel(
            NotificationChannel(
                CHANNEL, context.getString(R.string.status_channel_name), NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = context.getString(R.string.status_channel_desc)
                setShowBadge(false)
            },
        )

        val open = HomeWidgetLaunchIntent.getActivity(
            context, MainActivity::class.java, Uri.parse("aiusage://open?provider=${services.first().key}"),
        )
        val refresh = HomeWidgetBackgroundIntent.getBroadcast(
            context, Uri.parse("aiusage://refresh?provider=all"),
        )
        val notification = Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(collapsed(context, services))
            .setCustomBigContentView(expanded(context, services))
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_STATUS)
            .addAction(
                Notification.Action.Builder(
                    Icon.createWithResource(context, R.drawable.ic_widget_refresh),
                    context.getString(R.string.widget_refresh),
                    refresh,
                ).build(),
            )
            .build()
        nm.notify(TAG, ID, notification)
    }

    /** Connected services with at least one limit, in the order the app shows them. */
    private fun load(prefs: SharedPreferences): List<Service> {
        val keys = (prefs.getString("status.providers", null) ?: "claude,chatgpt")
            .split(',').filter { it.isNotBlank() }
        val out = ArrayList<Service>()
        for (key in keys) {
            val data = try {
                JSONObject(prefs.getString(key, null) ?: continue)
            } catch (_: Exception) {
                continue
            }
            val rows = data.optJSONArray("rows") ?: continue
            if (!data.optBoolean("connected", false) || rows.length() == 0) continue
            out.add(Service(key, data.optString("title", key), data.optString("updatedAt"), rows))
        }
        return out
    }

    /** Folded: one text line per service, e.g. "Claude  5시간 0% · 주간 78%". */
    private fun collapsed(context: Context, services: List<Service>): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.status_collapsed)
        val text = services.take(2).joinToString("\n") { s ->
            val parts = (0 until s.rows.length()).mapNotNull { s.rows.optJSONObject(it) }
                .joinToString(" · ") { "${it.optString("label")} ${it.optString("pctText")}" }
            "${s.title}  $parts"
        }
        v.setTextViewText(R.id.status_text, text)
        return v
    }

    /** Unfolded: every service with a bar per limit. */
    private fun expanded(context: Context, services: List<Service>): RemoteViews {
        val root = RemoteViews(context.packageName, R.layout.status_expanded)
        root.removeAllViews(R.id.status_list)
        for (s in services) {
            val head = RemoteViews(context.packageName, R.layout.status_service)
            head.setTextViewText(R.id.status_title, s.title)
            head.setTextViewText(R.id.status_updated, s.updatedAt)
            root.addView(R.id.status_list, head)
            for (i in 0 until s.rows.length()) {
                val row = s.rows.optJSONObject(i) ?: continue
                root.addView(R.id.status_list, bindRow(context, row))
            }
        }
        return root
    }

    private fun bindRow(context: Context, row: JSONObject): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.status_row)
        v.setTextViewText(R.id.status_label, row.optString("label"))
        v.setTextViewText(R.id.status_pct, row.optString("pctText"))
        val sub = row.optString("sub")
        v.setTextViewText(R.id.status_sub, sub)
        // Kept in place when empty, so every bar has the same length.
        v.setViewVisibility(R.id.status_sub, if (sub.isEmpty()) View.INVISIBLE else View.VISIBLE)
        val pct = row.optInt("pct", 0).coerceIn(0, 100)
        // One bar per color, as in the widget (no recoloring before API 31).
        val bars = mapOf(
            "green" to R.id.status_bar_green, "blue" to R.id.status_bar_blue,
            "orange" to R.id.status_bar_orange, "red" to R.id.status_bar_red,
        )
        val color = row.optString("color", "green")
        for ((name, id) in bars) {
            val on = name == color
            v.setViewVisibility(id, if (on) View.VISIBLE else View.GONE)
            if (on) v.setProgressBar(id, 100, pct, false)
        }
        return v
    }
}
