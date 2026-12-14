cat << 'EOF' > app/src/main/java/com/udemyvoice/translator/MainActivity.kt
package com.udemyvoice.translator

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.speech.tts.TextToSpeech
import android.widget.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import java.util.Locale

class MainActivity : AppCompatActivity() {
    private lateinit var etApiKey: EditText
    private lateinit var rbHindi: RadioButton
    private lateinit var rbTamil: RadioButton
    private var testTts: TextToSpeech? = null

    private val captureLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { res ->
        val apiKey = etApiKey.text.toString().trim()
        val lang = if (rbTamil.isChecked) "Tamil" else "Hindi"
        val intent = Intent(this, TranslationOverlayService::class.java).apply {
            putExtra("API_KEY", apiKey)
            putExtra("LANG", lang)
            if (res.resultCode == Activity.RESULT_OK && res.data != null) {
                putExtra("RESULT_CODE", res.resultCode)
                putExtra("DATA", res.data)
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(intent) else startService(intent)
        moveTaskToBack(true)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        etApiKey = findViewById(R.id.etApiKey)
        rbHindi = findViewById(R.id.rbHindi)
        rbTamil = findViewById(R.id.rbTamil)

        val prefs = getSharedPreferences("udemy_voice_prefs", Context.MODE_PRIVATE)
        etApiKey.setText(prefs.getString("api_key", ""))
        if (prefs.getString("lang", "Hindi") == "Tamil") rbTamil.isChecked = true
        testTts = TextToSpeech(this) { }

        findViewById<Button>(R.id.btnTestVoice).setOnClickListener {
            if (rbTamil.isChecked) {
                testTts?.language = Locale("ta", "IN")
                testTts?.speak("Vanakkam, ungal course translation voice ready aaga ullathu.", TextToSpeech.QUEUE_FLUSH, null, "test")
            } else {
                testTts?.language = Locale("hi", "IN")
                testTts?.speak("Namaste, aapki course translation voice bilkul ready hai.", TextToSpeech.QUEUE_FLUSH, null, "test")
            }
        }

        findViewById<Button>(R.id.btnStart).setOnClickListener {
            val key = etApiKey.text.toString().trim()
            if (key.isEmpty()) {
                Toast.makeText(this, "Pehle Gemini API Key paste karein", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }
            val lang = if (rbTamil.isChecked) "Tamil" else "Hindi"
            prefs.edit().putString("api_key", key).putString("lang", lang).apply()

            if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), 101)
                return@setOnClickListener
            }
            if (!Settings.canDrawOverlays(this)) {
                Toast.makeText(this, "Overlay permission Allow karein", Toast.LENGTH_LONG).show()
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
                return@setOnClickListener
            }
            val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            captureLauncher.launch(mpm.createScreenCaptureIntent())
        }
    }

    override fun onDestroy() {
        testTts?.shutdown()
        super.onDestroy()
    }
}
EOF

