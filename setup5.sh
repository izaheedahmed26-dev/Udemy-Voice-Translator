cat << 'EOF' > app/src/main/java/com/udemyvoice/translator/LiveCourseInterpreter.kt
package com.udemyvoice.translator

import android.content.Context
import android.media.*
import android.media.audiofx.*
import android.media.projection.MediaProjection
import android.os.Build
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Base64
import okhttp3.*
import okio.ByteString
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale
import java.util.concurrent.TimeUnit
import kotlin.math.abs

class LiveCourseInterpreter(
    private val context: Context,
    private val apiKey: String,
    private val targetLanguage: String,
    private val mediaProjection: MediaProjection?,
    private val onStatus: (String) -> Unit,
    private val onCaption: (String) -> Unit
) {
    private val client = OkHttpClient.Builder().connectTimeout(30, TimeUnit.SECONDS).readTimeout(0, TimeUnit.MILLISECONDS).build()
    private var webSocket: WebSocket? = null
    private var internalRecord: AudioRecord? = null
    private var micRecord: AudioRecord? = null
    private var aec: AcousticEchoCanceler? = null
    private var ns: NoiseSuppressor? = null
    private var agc: AutomaticGainControl? = null
    private var tts: TextToSpeech? = null
    private var focusRequest: AudioFocusRequest? = null
    @Volatile private var isTtsReady = false
    @Volatile private var isStreaming = false
    @Volatile private var isSetupDone = false
    private var captureThread: Thread? = null
    private val phraseBuffer = StringBuilder()

    fun start() {
        if (isStreaming) return
        isSetupDone = false; phraseBuffer.clear()
        onStatus("Connecting ($targetLanguage)...")
        duckBackgroundVideoAudio()

        tts = TextToSpeech(context.applicationContext) { status ->
            if (status == TextToSpeech.SUCCESS) {
                tts?.language = if (targetLanguage.equals("Tamil", true)) Locale("ta", "IN") else Locale("hi", "IN")
                tts?.setSpeechRate(1.15f); tts?.setPitch(1.0f)
                tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(id: String?) { onStatus("Live ($targetLanguage • Speaking)") }
                    override fun onDone(id: String?) { if (isStreaming) onStatus("Live ($targetLanguage • Listening)") }
                    @Deprecated("Deprecated") override fun onError(id: String?) {}
                })
                isTtsReady = true
            }
        }

        val url = "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=$apiKey"
        webSocket = client.newWebSocket(Request.Builder().url(url).build(), object : WebSocketListener() {
            override fun onOpen(ws: WebSocket, res: Response) {
                onStatus("Setting up...")
                val vad = JSONObject().put("activityHandling", "NO_INTERRUPTION").put(
                    "automaticActivityDetection", JSONObject().put("disabled", false)
                        .put("startOfSpeechSensitivity", "START_SENSITIVITY_HIGH")
                        .put("endOfSpeechSensitivity", "END_SENSITIVITY_HIGH")
                        .put("prefixPaddingMs", 40).put("silenceDurationMs", 200)
                )
                val setup = JSONObject().put("setup", JSONObject()
                    .put("model", "models/gemini-2.5-flash-native-audio-preview-09-2025")
                    .put("generationConfig", JSONObject().put("responseModalities", JSONArray().put("AUDIO")).put("temperature", 0.2))
                    .put("realtimeInputConfig", vad).put("outputAudioTranscription", JSONObject())
                    .put("systemInstruction", JSONObject().put("parts", JSONArray().put(JSONObject().put("text",
                        "You are a fast simultaneous interpreter for an online course. Immediately translate incoming English speech into short, natural, spoken $targetLanguage phrases. Output ONLY in $targetLanguage."
                    ))))
                )
                ws.send(setup.toString())
            }
            override fun onMessage(ws: WebSocket, text: String) = handleMessage(text)
            override fun onMessage(ws: WebSocket, bytes: ByteString) = handleMessage(bytes.utf8())
            override fun onFailure(ws: WebSocket, t: Throwable, res: Response?) { onStatus("Net Error"); stop() }
            override fun onClosed(ws: WebSocket, code: Int, reason: String) { onStatus("Closed ($code)"); stop() }
        })
    }

    private fun duckBackgroundVideoAudio() {
        try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK).setAudioAttributes(attrs).setAcceptsDelayedFocusGain(true).setOnAudioFocusChangeListener {}.build()
                focusRequest = req; am.requestAudioFocus(req)
            } else { @Suppress("DEPRECATION") am.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK) }
        } catch (_: Exception) {}
    }

    private fun releaseVideoDucking() {
        try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) focusRequest?.let { am.abandonAudioFocusRequest(it) }
            else @Suppress("DEPRECATION") am.abandonAudioFocus(null)
        } catch (_: Exception) {}
        focusRequest = null
    }

    private fun speakPhrase(rawText: String) {
        val clean = rawText.trim()
        if (clean.isEmpty() || !isTtsReady) return
        onCaption(clean)
        val params = Bundle().apply {
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
            putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_MUSIC)
        }
        tts?.speak(clean, TextToSpeech.QUEUE_ADD, params, "utt_${System.nanoTime()}")
    }

    private fun handleMessage(text: String) {
        try {
            val root = JSONObject(text)
            if (root.has("setupComplete")) { isSetupDone = true; startHybridCapture(); return }
            root.optJSONObject("error")?.let { onStatus("API: ${it.optString("message").take(26)}"); return }
            val sc = root.optJSONObject("serverContent") ?: return
            val outTrans = sc.optJSONObject("outputTranscription")?.optString("text") ?: ""
            if (outTrans.isNotEmpty()) {
                phraseBuffer.append(outTrans)
                val cur = phraseBuffer.toString()
                if (cur.contains("।") || cur.contains(".") || cur.contains("?") || cur.contains(",") || cur.length >= 28) {
                    speakPhrase(cur); phraseBuffer.clear()
                }
            }
            if (sc.optBoolean("turnComplete", false) && phraseBuffer.isNotEmpty()) {
                speakPhrase(phraseBuffer.toString()); phraseBuffer.clear()
            }
        } catch (_: Exception) {}
    }

    private fun maxAmp(buf: ByteArray, len: Int): Int {
        var peak = 0; var i = 0
        while (i + 1 < len) {
            val a = abs((buf[i + 1].toInt() shl 8) or (buf[i].toInt() and 0xFF))
            if (a > peak) peak = a; i += 2
        }
        return peak
    }

    private fun startHybridCapture() {
        val inBuf = maxOf(AudioRecord.getMinBufferSize(16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT) * 2, 3200)
        try {
            if (mediaProjection != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val cfg = AudioPlaybackCaptureConfiguration.Builder(mediaProjection).addMatchingUsage(AudioAttributes.USAGE_MEDIA).addMatchingUsage(AudioAttributes.USAGE_UNKNOWN).build()
                internalRecord = AudioRecord.Builder().setAudioFormat(AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(16000).setChannelMask(AudioFormat.CHANNEL_IN_MONO).build())
                    .setBufferSizeInBytes(inBuf).setAudioPlaybackCaptureConfig(cfg).build()
                internalRecord?.startRecording()
            }
            micRecord = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, inBuf)
            if (micRecord?.state != AudioRecord.STATE_INITIALIZED) {
                micRecord?.release()
                micRecord = AudioRecord(MediaRecorder.AudioSource.MIC, 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, inBuf)
            }
            val sid = micRecord?.audioSessionId ?: 0
            if (sid != 0) {
                if (AcousticEchoCanceler.isAvailable()) aec = AcousticEchoCanceler.create(sid)?.apply { enabled = true }
                if (NoiseSuppressor.isAvailable()) ns = NoiseSuppressor.create(sid)?.apply { enabled = true }
                if (AutomaticGainControl.isAvailable()) agc = AutomaticGainControl.create(sid)?.apply { enabled = true }
            }
            micRecord?.startRecording(); isStreaming = true; onStatus("Live ($targetLanguage • Listening)")

            captureThread = Thread {
                val intBuf = ByteArray(1280); val micBuf = ByteArray(1280); var silentFrames = 0
                while (isStreaming) {
                    var activeBuf: ByteArray? = null; var activeLen = 0
                    if (internalRecord != null) {
                        val nInt = internalRecord?.read(intBuf, 0, intBuf.size) ?: -1
                        if (nInt > 0 && maxAmp(intBuf, nInt) > 60) { activeBuf = intBuf; activeLen = nInt; silentFrames = 0 }
                        else silentFrames++
                    }
                    val nMic = micRecord?.read(micBuf, 0, micBuf.size) ?: -1
                    if (activeBuf == null && nMic > 0 && (internalRecord == null || silentFrames > 15)) { activeBuf = micBuf; activeLen = nMic }
                    if (activeBuf != null && activeLen > 0 && isSetupDone) {
                        var i = 0
                        while (i + 1 < activeLen) {
                            val sample = (activeBuf[i + 1].toInt() shl 8) or (activeBuf[i].toInt() and 0xFF)
                            val boosted = (sample * 1.9f).toInt().coerceIn(-32768, 32767)
                            activeBuf[i] = (boosted and 0xFF).toByte(); activeBuf[i + 1] = ((boosted shr 8) and 0xFF).toByte(); i += 2
                        }
                        val b64 = Base64.encodeToString(activeBuf, 0, activeLen, Base64.NO_WRAP)
                        webSocket?.send(JSONObject().put("realtimeInput", JSONObject().put("audio", JSONObject().put("mimeType", "audio/pcm;rate=16000").put("data", b64))).toString())
                    }
                }
            }.apply { start() }
        } catch (_: Exception) { onStatus("Audio capture error"); stop() }
    }

    fun stop() {
        isStreaming = false; isSetupDone = false; phraseBuffer.clear(); releaseVideoDucking()
        try {
            captureThread?.interrupt(); tts?.stop(); tts?.shutdown()
            aec?.release(); ns?.release(); agc?.release()
            internalRecord?.stop(); internalRecord?.release(); micRecord?.stop(); micRecord?.release()
            webSocket?.close(1000, "Stop")
        } catch (_: Exception) {}
        tts = null; aec = null; ns = null; agc = null; internalRecord = null; micRecord = null; webSocket = null
    }
}
EOF

