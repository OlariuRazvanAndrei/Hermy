package com.hermes.hermes_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import java.util.Locale
import kotlin.math.abs

/**
 * Floating "how long have I been scrolling" timer.
 *
 * While one of the watched apps (Instagram, YouTube, TikTok...) is in the
 * foreground, a small semi-transparent timer sits in a corner of the screen.
 * The user drags it anywhere; on release it snaps to the nearest side and the
 * position is remembered. It only reads which app is in front (usage access),
 * never what is on screen.
 */
class ScrollTimerService : Service() {

    companion object {
        const val EXTRA_PACKAGES = "packages"

        private const val CHANNEL_ID = "hermes_scroll_timer"
        private const val NOTIFICATION_ID = 4107
        private const val PREFS = "hermes_scroll_timer"
        private const val KEY_PACKAGES = "packages"
        private const val KEY_X = "x"
        private const val KEY_Y = "y"
        private const val KEY_ON_RIGHT = "on_right"

        private const val TICK_MS = 1_000L

        // A quick trip out (a notification, a reply) continues the same session;
        // a longer break starts the timer from zero.
        private const val SESSION_GRACE_MS = 30_000L

        // After this long the timer turns caramel: a gentle "you've been here a while".
        private const val LONG_SESSION_MS = 10 * 60_000L

        private const val PETROL = 0x1E4D5B
        private const val CARAMEL = 0xC28452
        private const val CREAM = 0xFDEEDB
        private const val BACKGROUND_ALPHA = 0xB3 // ~70% opaque
        private const val DRAG_SLOP_PX = 12

        @Volatile
        var isRunning = false
            private set

        fun start(context: Context, packages: List<String>) {
            val intent = Intent(context, ScrollTimerService::class.java)
                .putStringArrayListExtra(EXTRA_PACKAGES, ArrayList(packages))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, ScrollTimerService::class.java))
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private val tick = object : Runnable {
        override fun run() {
            update()
            handler.postDelayed(this, TICK_MS)
        }
    }

    private lateinit var windowManager: WindowManager
    private lateinit var usageStats: UsageStatsManager
    private lateinit var powerManager: PowerManager

    private var watched: Set<String> = emptySet()
    private var foregroundPackage: String? = null
    private var lastEventQuery = 0L

    private var sessionPackage: String? = null
    private var sessionStart = 0L
    private var leftAt = 0L

    private var overlay: LinearLayout? = null
    private var timeText: TextView? = null
    private var appText: TextView? = null
    private var overlayParams: WindowManager.LayoutParams? = null
    private val labels = mutableMapOf<String, String>()

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        usageStats = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        // Look back a little so an app that is already open is found on the first tick.
        lastEventQuery = System.currentTimeMillis() - 10 * 60_000L
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startInForeground()
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val fromIntent = intent?.getStringArrayListExtra(EXTRA_PACKAGES)
        if (fromIntent != null) {
            prefs.edit().putStringSet(KEY_PACKAGES, fromIntent.toSet()).apply()
        }
        // A restart by the system (START_STICKY) has no intent: use the saved list.
        watched = fromIntent?.toSet() ?: prefs.getStringSet(KEY_PACKAGES, emptySet()) ?: emptySet()

        if (!isRunning) {
            isRunning = true
            handler.post(tick)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacks(tick)
        hideOverlay()
        super.onDestroy()
    }

    private fun startInForeground() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Cronometru anti-scroll",
                NotificationManager.IMPORTANCE_MIN,
            )
            channel.description = "Arată cât timp stai pe aplicațiile de scroll."
            channel.setShowBadge(false)
            manager.createNotificationChannel(channel)
        }

        val openApp = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_hermi)
            .setContentTitle("Hermi ține ceasul")
            .setContentText("Apare un cronometru când deschizi aplicațiile de scroll.")
            .setContentIntent(openApp)
            .setOngoing(true)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun update() {
        val now = System.currentTimeMillis()
        readForegroundApp(now)

        val current = if (powerManager.isInteractive) foregroundPackage else null
        if (current == null || current !in watched || !Settings.canDrawOverlays(this)) {
            if (sessionPackage != null && leftAt == 0L) leftAt = now
            hideOverlay()
            return
        }

        val isNewSession = current != sessionPackage ||
            (leftAt != 0L && now - leftAt > SESSION_GRACE_MS)
        if (isNewSession) {
            sessionPackage = current
            sessionStart = now
        } else if (leftAt != 0L) {
            // The few seconds spent elsewhere don't count as scrolling.
            sessionStart += now - leftAt
        }
        leftAt = 0L

        showOverlay()
        render(current, now - sessionStart)
    }

    /** Follows "which app is in front" from the usage events since the last tick. */
    private fun readForegroundApp(now: Long) {
        val events = try {
            usageStats.queryEvents(lastEventQuery, now)
        } catch (error: SecurityException) {
            return // usage access was taken away: nothing to show
        }
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            // MOVE_TO_FOREGROUND has the same value as ACTIVITY_RESUMED (API 29+).
            @Suppress("DEPRECATION")
            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                foregroundPackage = event.packageName
            }
        }
        lastEventQuery = now
    }

    private fun render(packageName: String, elapsedMs: Long) {
        val totalSeconds = elapsedMs / 1000
        val hours = totalSeconds / 3600
        val minutes = (totalSeconds % 3600) / 60
        val seconds = totalSeconds % 60
        timeText?.text = if (hours > 0) {
            String.format(Locale.ROOT, "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            String.format(Locale.ROOT, "%02d:%02d", minutes, seconds)
        }
        appText?.text = "pe ${labelFor(packageName)}"

        val color = if (elapsedMs >= LONG_SESSION_MS) CARAMEL else PETROL
        (overlay?.background as? GradientDrawable)?.setColor(Color.argb(
            BACKGROUND_ALPHA,
            (color shr 16) and 0xFF,
            (color shr 8) and 0xFF,
            color and 0xFF,
        ))
    }

    private fun labelFor(packageName: String): String = labels.getOrPut(packageName) {
        try {
            val info = packageManager.getApplicationInfo(packageName, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (error: PackageManager.NameNotFoundException) {
            packageName.substringAfterLast('.')
        }
    }

    private fun showOverlay() {
        if (overlay != null) return
        val cream = Color.rgb((CREAM shr 16) and 0xFF, (CREAM shr 8) and 0xFF, CREAM and 0xFF)

        val time = TextView(this).apply {
            setTextColor(cream)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            // Digits of equal width: the timer doesn't jiggle every second.
            fontFeatureSettings = "tnum"
        }
        val app = TextView(this).apply {
            setTextColor(cream)
            alpha = 0.85f
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
        }
        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(14), dp(8), dp(14), dp(8))
            background = GradientDrawable().apply { cornerRadius = dp(18).toFloat() }
            alpha = 0.9f
            addView(time)
            addView(app)
            contentDescription = "Cronometru Hermes. Trage ca să îl muți."
        }

        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        @Suppress("DEPRECATION")
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            // Touches outside the timer go to the app underneath.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = prefs.getInt(KEY_X, dp(16))
            y = prefs.getInt(KEY_Y, dp(96))
        }

        container.setOnTouchListener(DragListener(params))
        try {
            windowManager.addView(container, params)
        } catch (error: RuntimeException) {
            return // overlay permission revoked between the check and now
        }
        overlay = container
        timeText = time
        appText = app
        overlayParams = params

        // The screen may have rotated or changed size since the position was saved.
        container.post {
            if (prefs.getBoolean(KEY_ON_RIGHT, false)) snapToSide(container, params, toRight = true)
            clampToScreen(container, params)
        }
    }

    private fun hideOverlay() {
        val view = overlay ?: return
        try {
            windowManager.removeView(view)
        } catch (error: IllegalArgumentException) {
            // Already detached.
        }
        overlay = null
        timeText = null
        appText = null
        overlayParams = null
    }

    private inner class DragListener(private val params: WindowManager.LayoutParams) : View.OnTouchListener {
        private var startX = 0
        private var startY = 0
        private var touchX = 0f
        private var touchY = 0f
        private var dragging = false

        override fun onTouch(view: View, event: MotionEvent): Boolean {
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startX = params.x
                    startY = params.y
                    touchX = event.rawX
                    touchY = event.rawY
                    dragging = false
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - touchX
                    val dy = event.rawY - touchY
                    if (!dragging && (abs(dx) > DRAG_SLOP_PX || abs(dy) > DRAG_SLOP_PX)) dragging = true
                    if (dragging) {
                        params.x = startX + dx.toInt()
                        params.y = startY + dy.toInt()
                        windowManager.updateViewLayout(view, params)
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (dragging) {
                        val center = params.x + view.width / 2
                        snapToSide(view, params, toRight = center > screenWidth() / 2)
                        clampToScreen(view, params)
                        savePosition(params, onRight = center > screenWidth() / 2)
                    } else {
                        view.performClick()
                    }
                }
            }
            return true
        }
    }

    private fun snapToSide(view: View, params: WindowManager.LayoutParams, toRight: Boolean) {
        params.x = if (toRight) screenWidth() - view.width - dp(12) else dp(12)
        windowManager.updateViewLayout(view, params)
    }

    private fun clampToScreen(view: View, params: WindowManager.LayoutParams) {
        val maxY = resources.displayMetrics.heightPixels - view.height - dp(24)
        params.y = params.y.coerceIn(dp(24), maxY.coerceAtLeast(dp(24)))
        params.x = params.x.coerceIn(0, (screenWidth() - view.width).coerceAtLeast(0))
        windowManager.updateViewLayout(view, params)
    }

    private fun savePosition(params: WindowManager.LayoutParams, onRight: Boolean) {
        getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putInt(KEY_X, params.x)
            .putInt(KEY_Y, params.y)
            .putBoolean(KEY_ON_RIGHT, onRight)
            .apply()
    }

    private fun screenWidth(): Int = resources.displayMetrics.widthPixels

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()
}
