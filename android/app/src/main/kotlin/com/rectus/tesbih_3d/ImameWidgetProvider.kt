package com.rectus.tesbih_3d

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class ImameWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action != ACTION_INCREMENT) return

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val beadMode = if (prefs.getInt(KEY_BEAD_MODE, 33) == 99) 99 else 33
        val currentBead = prefs.getInt(KEY_BEAD_COUNT, 0)
        val currentRound = prefs.getInt(KEY_ROUND_COUNT, 0)
        val currentLifetime = prefs.getInt(KEY_LIFETIME_COUNT, 0)
        val currentPending = prefs.getInt(KEY_PENDING_DELTA, 0)
        val storedTodayKey = prefs.getString(KEY_TODAY_KEY, "") ?: ""
        val currentTodayKey = todayKey()
        val baseToday = if (storedTodayKey == currentTodayKey) {
            prefs.getInt(KEY_TODAY_COUNT, 0)
        } else {
            0
        }

        val rawNext = currentBead + 1
        val nextBead = if (rawNext >= beadMode) 0 else rawNext
        val nextRound = if (rawNext >= beadMode) currentRound + 1 else currentRound

        prefs.edit()
            .putInt(KEY_BEAD_COUNT, nextBead)
            .putInt(KEY_ROUND_COUNT, nextRound)
            .putInt(KEY_TODAY_COUNT, baseToday + 1)
            .putString(KEY_TODAY_KEY, currentTodayKey)
            .putInt(KEY_LIFETIME_COUNT, currentLifetime + 1)
            .putInt(KEY_PENDING_DELTA, currentPending + 1)
            .apply()

        if (prefs.getBoolean(KEY_HAPTICS_ENABLED, true)) {
            triggerHapticTap(context)
        }

        updateAllWidgets(context)
    }

    companion object {
        const val PREFS_NAME = "imame_home_widget"
        const val ACTION_INCREMENT = "com.rectus.tesbih_3d.ACTION_WIDGET_INCREMENT"

        private const val KEY_DHIKR_TITLE = "dhikrTitle"
        private const val KEY_DHIKR_ARABIC = "dhikrArabic"
        private const val KEY_BEAD_COUNT = "beadCount"
        private const val KEY_BEAD_MODE = "beadMode"
        private const val KEY_ROUND_COUNT = "roundCount"
        private const val KEY_TODAY_COUNT = "todayCount"
        private const val KEY_TODAY_KEY = "todayKey"
        private const val KEY_LIFETIME_COUNT = "lifetimeCount"
        private const val KEY_LANGUAGE_CODE = "languageCode"
        private const val KEY_HAPTICS_ENABLED = "hapticsEnabled"
        private const val KEY_ACCENT_ARGB = "accentArgb"
        private const val KEY_PENDING_DELTA = "pendingDelta"

        fun todayKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun saveSnapshotAndRefresh(context: Context, args: Map<String, Any?>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val beadMode = ((args[KEY_BEAD_MODE] as? Number)?.toInt() ?: 33).let {
                if (it == 99) 99 else 33
            }
            prefs.edit()
                .putString(KEY_DHIKR_TITLE, (args[KEY_DHIKR_TITLE] as? String) ?: "Sübhanallah")
                .putString(KEY_DHIKR_ARABIC, (args[KEY_DHIKR_ARABIC] as? String) ?: "")
                .putInt(KEY_BEAD_COUNT, (args[KEY_BEAD_COUNT] as? Number)?.toInt() ?: 0)
                .putInt(KEY_BEAD_MODE, beadMode)
                .putInt(KEY_ROUND_COUNT, (args[KEY_ROUND_COUNT] as? Number)?.toInt() ?: 0)
                .putInt(KEY_TODAY_COUNT, (args[KEY_TODAY_COUNT] as? Number)?.toInt() ?: 0)
                .putString(KEY_TODAY_KEY, (args[KEY_TODAY_KEY] as? String) ?: todayKey())
                .putInt(KEY_LIFETIME_COUNT, (args[KEY_LIFETIME_COUNT] as? Number)?.toInt() ?: 0)
                .putString(KEY_LANGUAGE_CODE, (args[KEY_LANGUAGE_CODE] as? String) ?: "tr")
                .putBoolean(KEY_HAPTICS_ENABLED, (args[KEY_HAPTICS_ENABLED] as? Boolean) ?: true)
                .putLong(KEY_ACCENT_ARGB, (args[KEY_ACCENT_ARGB] as? Number)?.toLong() ?: 0xFFD4B886L)
                .apply()
            updateAllWidgets(context)
        }

        fun consumePendingDelta(context: Context): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val pending = prefs.getInt(KEY_PENDING_DELTA, 0)
            if (pending > 0) {
                prefs.edit().putInt(KEY_PENDING_DELTA, 0).apply()
            }
            return if (pending > 0) pending else 0
        }

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, ImameWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val dhikrTitle = prefs.getString(KEY_DHIKR_TITLE, null)?.takeIf { it.isNotBlank() }
                ?: "Sübhanallah"
            val dhikrArabic = prefs.getString(KEY_DHIKR_ARABIC, "") ?: ""
            val beadCount = prefs.getInt(KEY_BEAD_COUNT, 0)
            val beadMode = if (prefs.getInt(KEY_BEAD_MODE, 33) == 99) 99 else 33
            val roundCount = prefs.getInt(KEY_ROUND_COUNT, 0)
            val storedTodayKey = prefs.getString(KEY_TODAY_KEY, "") ?: ""
            val todayCount = if (storedTodayKey == todayKey()) {
                prefs.getInt(KEY_TODAY_COUNT, 0)
            } else {
                0
            }
            val lang = prefs.getString(KEY_LANGUAGE_CODE, "tr") ?: "tr"

            val views = RemoteViews(context.packageName, R.layout.imame_widget)
            views.setTextViewText(R.id.widget_brand, "İMAME")
            views.setTextViewText(R.id.widget_dhikr_title, dhikrTitle)
            if (dhikrArabic.isBlank()) {
                views.setViewVisibility(R.id.widget_dhikr_arabic, View.GONE)
            } else {
                views.setViewVisibility(R.id.widget_dhikr_arabic, View.VISIBLE)
                views.setTextViewText(R.id.widget_dhikr_arabic, dhikrArabic)
            }

            val roundLabel = if (lang == "en") {
                "$beadCount / $beadMode · $roundCount RND"
            } else {
                "$beadCount / $beadMode · $roundCount TUR"
            }
            val todayLabel = if (lang == "en") "Today: $todayCount" else "Bugün: $todayCount"
            views.setTextViewText(R.id.widget_round_meta, roundLabel)
            views.setTextViewText(R.id.widget_today_meta, todayLabel)
            views.setTextViewText(R.id.widget_count_number, "$beadCount")

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPending = PendingIntent.getActivity(
                context,
                widgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_open_area, openPending)

            val incIntent = Intent(context, ImameWidgetProvider::class.java).apply {
                action = ACTION_INCREMENT
            }
            val incPending = PendingIntent.getBroadcast(
                context,
                0,
                incIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_btn_increment, incPending)

            manager.updateAppWidget(widgetId, views)
        }

        private fun triggerHapticTap(context: Context) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                        as? VibratorManager
                    vm?.defaultVibrator?.vibrate(
                        VibrationEffect.createOneShot(14L, VibrationEffect.DEFAULT_AMPLITUDE),
                    )
                } else {
                    @Suppress("DEPRECATION")
                    val vib = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vib?.vibrate(
                            VibrationEffect.createOneShot(14L, VibrationEffect.DEFAULT_AMPLITUDE),
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        vib?.vibrate(14L)
                    }
                }
            } catch (_: Throwable) {
                // Ignore vibration errors on restricted devices
            }
        }
    }
}
