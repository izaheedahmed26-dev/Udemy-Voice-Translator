cat << 'EOF' > app/src/main/java/com/udemyvoice/translator/TranslationOverlayService.kt
package com.udemyvoice.translator

import android.app.*
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.IBinder
import android.view.*
import android.widget.Button
import android.widget.TextView
import androidx.core.app.NotificationCompat

class TranslationOverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var projection: MediaProjection? = null
    private var liveClient: LiveCourseInterpreter? = null
    private var currentLang = "Hindi"
    private var currentApiKey = ""
    private var isPaused = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForegroundNotification()
        currentApiKey = intent?.getStringExtra("API_KEY") ?: ""
        currentLang = intent?.getStringExtra("LANG") ?: "Hindi"
        val resCode = intent?.getIntExtra("RESULT_CODE", Activity.RESULT_CANCELED) ?: Activity.RESULT_CANCELED
        val data: Intent? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent?.getParcelableExtra("DATA", Intent::class.java)
        } else {
            @Suppress("DEPRECATION") intent?.getParcelableExtra("DATA")
        }
        if (resCode == Activity.RESULT_OK && data != null) {
            val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            projection = mpm.getMediaProjection(resCode, data)
        }
        showOverlay()
        startInterpreter()
        return START_NOT_STICKY
    }

    private fun startForegroundNotification() {
        val chId = "udemy_voice_channel"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(NotificationChannel(chId, "Udemy Live Voice", NotificationManager.IMPORTANCE_LOW))
        }
        val notif = NotificationCompat.Builder(this, chId)
            .setContentTitle("Udemy Voice Live")
            .setContentText("Course translation active ($currentLang)")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .build()
        startForeground(1, notif)
    }

    private fun showOverlay() {
        if (overlayView != null) return
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        overlayView = LayoutInflater.from(this).inflate(R.layout.overlay_bar, null)
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT, WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.TRANSLUCENT
        ).apply { gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL; y = 60 }

        val tvStatus = overlayView!!.findViewById<TextView>(R.id.tvStatus)
        val btnLang = overlayView!!.findViewById<Button>(R.id.btnLangToggle)
        val btnPause = overlayView!!.findViewById<Button>(R.id.btnPauseResume)
        val btnClose = overlayView!!.findViewById<Button>(R.id.btnClose)

        btnLang.setOnClickListener {
            currentLang = if (currentLang == "Hindi") "Tamil" else "Hindi"
            tvStatus.text = "Switching to $currentLang..."
            liveClient?.stop()
            startInterpreter()
        }
        btnPause.setOnClickListener {
            isPaused = !isPaused
            if (isPaused) { btnPause.text = "Play"; tvStatus.text = "Paused"; liveClient?.stop() }
            else { btnPause.text = "Pause"; startInterpreter() }
        }
        btnClose.setOnClickListener { stopSelf() }

        var initialY = 0; var initialTouchY = 0f
        overlayView!!.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> { initialY = params.y; initialTouchY = event.rawY; true }
                MotionEvent.ACTION_MOVE -> { params.y = initialY + (event.rawY - initialTouchY).toInt(); windowManager?.updateViewLayout(overlayView, params); true }
                else -> false
            }
        }
        windowManager?.addView(overlayView, params)
    }

    private fun startInterpreter() {
        val tvStatus = overlayView?.findViewById<TextView>(R.id.tvStatus)
        val tvLiveText = overlayView?.findViewById<TextView>(R.id.tvLiveText)
        liveClient = LiveCourseInterpreter(
            context = this, apiKey = currentApiKey, targetLanguage = currentLang, mediaProjection = projection,
            onStatus = { st -> tvStatus?.post { tvStatus.text = st } },
            onCaption = { cap -> tvLiveText?.post { tvLiveText.text = cap } }
        ).apply { start() }
    }

    override fun onDestroy() {
        liveClient?.stop(); projection?.stop()
        overlayView?.let { windowManager?.removeView(it) }; overlayView = null
        super.onDestroy()
    }
}
EOF

