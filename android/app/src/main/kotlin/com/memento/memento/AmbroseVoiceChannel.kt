package com.memento.memento

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.UUID

object AmbroseVoiceChannel : TextToSpeech.OnInitListener {
    private const val METHOD_CHANNEL = "com.memento.memento/ambrose_voice"
    private const val EVENT_CHANNEL = "com.memento.memento/ambrose_voice_events"
    const val REQ_RECORD_AUDIO = 4102

    private var appContext: Context? = null
    private var activityRef: Activity? = null
    private var eventSink: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    // TTS state
    private var tts: TextToSpeech? = null
    private var ttsInitialized = false
    private var ttsInitError: String? = null
    private var pendingSpeakResult: MethodChannel.Result? = null
    private var pendingUtteranceId: String? = null
    private var currentSpeechRate: Float = 1.0f
    private var currentPitch: Float = 1.0f
    private var currentVolume: Float = 1.0f
    private var currentLanguageTag: String = "en-IN"

    // STT state
    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false
    private var continuousMode = false
    private var sttLanguageTag = "en-IN"
    private var pendingMicPermissionResult: MethodChannel.Result? = null

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        appContext = activity.applicationContext
        activityRef = activity

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasMicPermission" -> {
                        val ctx = appContext
                        val granted = ctx != null && ContextCompat.checkSelfPermission(
                            ctx, Manifest.permission.RECORD_AUDIO
                        ) == PackageManager.PERMISSION_GRANTED
                        result.success(granted)
                    }
                    "requestMicPermission" -> {
                        val act = activityRef
                        if (act == null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        if (ContextCompat.checkSelfPermission(
                                act, Manifest.permission.RECORD_AUDIO
                            ) == PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(true)
                        } else {
                            pendingMicPermissionResult = result
                            ActivityCompat.requestPermissions(
                                act,
                                arrayOf(Manifest.permission.RECORD_AUDIO),
                                REQ_RECORD_AUDIO
                            )
                        }
                    }
                    "isSpeechRecognitionAvailable" -> {
                        val ctx = appContext
                        result.success(ctx != null && SpeechRecognizer.isRecognitionAvailable(ctx))
                    }
                    "startListening" -> {
                        continuousMode = call.argument<Boolean>("continuous") ?: false
                        sttLanguageTag = call.argument<String>("language") ?: "en-IN"
                        startListeningInternal(result)
                    }
                    "stopListening" -> {
                        continuousMode = false
                        stopListeningInternal()
                        result.success(true)
                    }
                    "initTts" -> {
                        initTtsInternal(result)
                    }
                    "isTtsAvailable" -> {
                        result.success(ttsInitialized && tts != null)
                    }
                    "getAvailableVoices" -> {
                        val voices = tts?.voices?.map {
                            mapOf(
                                "name" to it.name,
                                "locale" to it.locale.toLanguageTag()
                            )
                        } ?: emptyList()
                        result.success(voices)
                    }
                    "setTtsConfig" -> {
                        currentSpeechRate = (call.argument<Double>("rate") ?: 1.0).toFloat()
                        currentPitch = (call.argument<Double>("pitch") ?: 1.0).toFloat()
                        currentVolume = (call.argument<Double>("volume") ?: 1.0).toFloat()
                        currentLanguageTag = call.argument<String>("language") ?: "en-IN"
                        applyTtsConfig()
                        result.success(true)
                    }
                    "speak" -> {
                        val text = call.argument<String>("text") ?: ""
                        val queueMode = call.argument<Boolean>("queue") ?: false
                        speakInternal(text, queueMode, result)
                    }
                    "stopSpeaking" -> {
                        tts?.stop()
                        pendingSpeakResult?.success(false)
                        pendingSpeakResult = null
                        emitEvent("tts_stopped", emptyMap())
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode == REQ_RECORD_AUDIO) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingMicPermissionResult?.success(granted)
            pendingMicPermissionResult = null
        }
    }

    private fun emitEvent(type: String, data: Map<String, Any?>) {
        mainHandler.post {
            val payload = HashMap<String, Any?>(data)
            payload["type"] = type
            eventSink?.success(payload)
        }
    }

    private fun initTtsInternal(result: MethodChannel.Result? = null) {
        val ctx = appContext
        if (ctx == null) {
            result?.error("NO_CONTEXT", "Application context unavailable", null)
            return
        }
        if (ttsInitialized && tts != null) {
            result?.success(true)
            return
        }
        tts = TextToSpeech(ctx) { status ->
            if (status == TextToSpeech.SUCCESS) {
                ttsInitialized = true
                ttsInitError = null
                applyTtsConfig()
                tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) {
                        emitEvent("tts_start", mapOf("utteranceId" to utteranceId))
                    }

                    override fun onDone(utteranceId: String?) {
                        mainHandler.post {
                            if (utteranceId == pendingUtteranceId) {
                                pendingSpeakResult?.success(true)
                                pendingSpeakResult = null
                                pendingUtteranceId = null
                            }
                        }
                        emitEvent("tts_done", mapOf("utteranceId" to utteranceId))
                    }

                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) {
                        mainHandler.post {
                            if (utteranceId == pendingUtteranceId) {
                                pendingSpeakResult?.error("TTS_ERROR", "Speech synthesis failed", null)
                                pendingSpeakResult = null
                                pendingUtteranceId = null
                            }
                        }
                        emitEvent("tts_error", mapOf("utteranceId" to utteranceId))
                    }
                })
                result?.success(true)
            } else {
                ttsInitialized = false
                ttsInitError = "TextToSpeech init failed with status $status"
                result?.error("TTS_INIT_FAILED", ttsInitError, null)
            }
        }
    }

    override fun onInit(status: Int) {}

    private fun applyTtsConfig() {
        val engine = tts ?: return
        engine.setSpeechRate(currentSpeechRate.coerceIn(0.5f, 2.0f))
        engine.setPitch(currentPitch.coerceIn(0.5f, 2.0f))
        val locale = Locale.forLanguageTag(currentLanguageTag)
        val res = engine.setLanguage(locale)
        if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
            engine.setLanguage(Locale.US)
        }
    }

    private fun speakInternal(text: String, queueMode: Boolean, result: MethodChannel.Result) {
        if (text.isBlank()) {
            result.success(true)
            return
        }
        if (!ttsInitialized || tts == null) {
            initTtsInternal(null)
            mainHandler.postDelayed({
                if (ttsInitialized && tts != null) {
                    speakNow(text, queueMode, result)
                } else {
                    result.error("TTS_UNAVAILABLE", ttsInitError ?: "TTS engine not ready", null)
                }
            }, 450)
            return
        }
        speakNow(text, queueMode, result)
    }

    private fun speakNow(text: String, queueMode: Boolean, result: MethodChannel.Result) {
        val engine = tts ?: run {
            result.error("TTS_UNAVAILABLE", "TTS engine is null", null)
            return
        }
        val utteranceId = UUID.randomUUID().toString()
        pendingSpeakResult = result
        pendingUtteranceId = utteranceId
        val params = Bundle().apply {
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, currentVolume.coerceIn(0.0f, 1.0f))
        }
        val mode = if (queueMode) TextToSpeech.QUEUE_ADD else TextToSpeech.QUEUE_FLUSH
        val status = engine.speak(text, mode, params, utteranceId)
        if (status != TextToSpeech.SUCCESS) {
            pendingSpeakResult = null
            pendingUtteranceId = null
            result.error("TTS_SPEAK_FAILED", "engine.speak returned $status", null)
        }
    }

    private fun startListeningInternal(result: MethodChannel.Result) {
        val ctx = appContext
        if (ctx == null) {
            result.error("NO_CONTEXT", "Context unavailable", null)
            return
        }
        if (ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED
        ) {
            result.error("MIC_PERMISSION_DENIED", "Microphone permission not granted", null)
            return
        }
        if (!SpeechRecognizer.isRecognitionAvailable(ctx)) {
            result.error("STT_UNAVAILABLE", "Speech recognition service unavailable on this device", null)
            return
        }
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
                speechRecognizer = SpeechRecognizer.createSpeechRecognizer(ctx).apply {
                    setRecognitionListener(object : RecognitionListener {
                        override fun onReadyForSpeech(params: Bundle?) {
                            isListening = true
                            emitEvent("stt_ready", emptyMap())
                        }
                        override fun onBeginningOfSpeech() {
                            emitEvent("stt_speech_start", emptyMap())
                        }
                        override fun onRmsChanged(rmsdB: Float) {
                            emitEvent("stt_rms", mapOf("rms" to rmsdB.toDouble()))
                        }
                        override fun onBufferReceived(buffer: ByteArray?) {}
                        override fun onEndOfSpeech() {
                            isListening = false
                            emitEvent("stt_speech_end", emptyMap())
                        }
                        override fun onError(error: Int) {
                            isListening = false
                            val msg = when (error) {
                                SpeechRecognizer.ERROR_AUDIO -> "Audio recording error"
                                SpeechRecognizer.ERROR_CLIENT -> "Client error"
                                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Microphone permission denied"
                                SpeechRecognizer.ERROR_NETWORK -> "Network error during recognition"
                                SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Network timeout"
                                SpeechRecognizer.ERROR_NO_MATCH -> "No speech recognized"
                                SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Recognizer busy"
                                SpeechRecognizer.ERROR_SERVER -> "Recognition server error"
                                SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "No speech input detected"
                                else -> "Recognition error ($error)"
                            }
                            emitEvent("stt_error", mapOf("code" to error, "message" to msg))
                            if (continuousMode && (error == SpeechRecognizer.ERROR_NO_MATCH || error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT)) {
                                mainHandler.postDelayed({ startRecognizerIntent() }, 300)
                            }
                        }
                        override fun onResults(results: Bundle?) {
                            isListening = false
                            val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            val text = matches?.firstOrNull() ?: ""
                            emitEvent("stt_result", mapOf("text" to text, "final" to true))
                            if (continuousMode) {
                                mainHandler.postDelayed({ startRecognizerIntent() }, 300)
                            }
                        }
                        override fun onPartialResults(partialResults: Bundle?) {
                            val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            val text = matches?.firstOrNull() ?: ""
                            if (text.isNotEmpty()) {
                                emitEvent("stt_partial", mapOf("text" to text, "final" to false))
                            }
                        }
                        override fun onEvent(eventType: Int, params: Bundle?) {}
                    })
                }
                startRecognizerIntent()
                result.success(true)
            } catch (e: Exception) {
                result.error("STT_START_FAILED", e.message, null)
            }
        }
    }

    private fun startRecognizerIntent() {
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, sttLanguageTag)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
        }
        speechRecognizer?.startListening(intent)
    }

    private fun stopListeningInternal() {
        mainHandler.post {
            isListening = false
            speechRecognizer?.stopListening()
        }
    }
}
