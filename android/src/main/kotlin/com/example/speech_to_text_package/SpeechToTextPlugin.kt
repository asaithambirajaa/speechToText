package com.example.speech_to_text_package

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler

class SpeechToTextPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {
    private lateinit var channel: MethodChannel
    private var activity: Activity? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var isContinuous = false
    private var currentLocale = "en-US"
    private var autoStopHandler: Handler? = null
    private var autoStopRunnable: Runnable? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "speech_to_text_package")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        destroyRecognizer()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        destroyRecognizer()
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        destroyRecognizer()
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initialize" -> {
                val act = activity
                if (act == null) {
                    result.success(false)
                    return
                }
                val available = SpeechRecognizer.isRecognitionAvailable(act)
                result.success(available)
            }
            "hasPermission" -> {
                val act = activity
                if (act == null) {
                    result.success(false)
                    return
                }
                val granted = ContextCompat.checkSelfPermission(act, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
                result.success(granted)
            }
            "requestPermission" -> {
                val act = activity
                if (act == null) {
                    result.success(false)
                    return
                }
                if (ContextCompat.checkSelfPermission(act, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                    result.success(true)
                } else {
                    ActivityCompat.requestPermissions(act, arrayOf(Manifest.permission.RECORD_AUDIO), 1)
                    result.success(true)
                }
            }
            "getAvailableLocales" -> {
                val locales = java.util.Locale.getAvailableLocales().map { "${it.language}-${it.country}" }.filter { it.length > 1 }
                result.success(locales)
            }
            "startListening" -> {
                val act = activity ?: run {
                    result.error("NO_ACTIVITY", "Activity not available", null)
                    return
                }
                currentLocale = call.argument<String>("locale") ?: "en-US"
                isContinuous = call.argument<Boolean>("continuous") ?: false
                val autoStopTimeout = call.argument<Int>("autoStopTimeout")

                startRecognition(act, currentLocale, autoStopTimeout)
                result.success(null)
            }
            "stopListening" -> {
                cancelAutoStop()
                speechRecognizer?.stopListening()
                result.success(null)
            }
            "cancelListening" -> {
                cancelAutoStop()
                speechRecognizer?.cancel()
                channel.invokeMethod("onListeningStopped", null)
                result.success(null)
            }
            "isAvailable" -> {
                val act = activity
                result.success(act != null && SpeechRecognizer.isRecognitionAvailable(act))
            }
            else -> result.notImplemented()
        }
    }

    private fun destroyRecognizer() {
        cancelAutoStop()
        speechRecognizer?.destroy()
        speechRecognizer = null
    }

    private fun startRecognition(act: Activity, locale: String, autoStopTimeout: Int?) {
        speechRecognizer?.destroy()
        speechRecognizer = SpeechRecognizer.createSpeechRecognizer(act).apply {
            setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {
                    channel.invokeMethod("onListeningStarted", null)
                    setupAutoStop(autoStopTimeout)
                }
                override fun onResults(results: Bundle?) {
                    cancelAutoStop()
                    val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val text = matches?.firstOrNull() ?: ""
                    channel.invokeMethod("onResult", mapOf("text" to text, "isFinal" to true))
                    if (isContinuous && activity != null) {
                        startRecognition(act, currentLocale, autoStopTimeout)
                    } else {
                        channel.invokeMethod("onListeningStopped", null)
                    }
                }
                override fun onPartialResults(partialResults: Bundle?) {
                    val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val text = matches?.firstOrNull() ?: ""
                    channel.invokeMethod("onResult", mapOf("text" to text, "isFinal" to false))
                }
                override fun onError(error: Int) {
                    cancelAutoStop()
                    if (isContinuous && activity != null && (error == SpeechRecognizer.ERROR_NO_MATCH || error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT)) {
                        Handler(Looper.getMainLooper()).postDelayed({
                            if (activity != null) {
                                startRecognition(act, currentLocale, autoStopTimeout)
                            }
                        }, 300)
                    } else {
                        // Sanitize error code to prevent log injection
                        val sanitizedError = when (error) {
                            SpeechRecognizer.ERROR_AUDIO -> "ERROR_AUDIO"
                            SpeechRecognizer.ERROR_CLIENT -> "ERROR_CLIENT"
                            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "ERROR_INSUFFICIENT_PERMISSIONS"
                            SpeechRecognizer.ERROR_NETWORK -> "ERROR_NETWORK"
                            SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "ERROR_NETWORK_TIMEOUT"
                            SpeechRecognizer.ERROR_NO_MATCH -> "ERROR_NO_MATCH"
                            SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "ERROR_RECOGNIZER_BUSY"
                            SpeechRecognizer.ERROR_SERVER -> "ERROR_SERVER"
                            SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "ERROR_SPEECH_TIMEOUT"
                            else -> "ERROR_UNKNOWN"
                        }
                        channel.invokeMethod("onError", "Speech recognition error: $sanitizedError")
                        channel.invokeMethod("onListeningStopped", null)
                    }
                }
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {
                    channel.invokeMethod("onSoundLevel", rmsdB.toDouble())
                }
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onEvent(eventType: Int, params: Bundle?) {}
            })
        }
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra("android.speech.extra.ENABLE_FORMATTING", false)
        }
        speechRecognizer?.startListening(intent)
    }

    private fun setupAutoStop(timeout: Int?) {
        if (timeout == null) return
        cancelAutoStop()
        autoStopHandler = Handler(Looper.getMainLooper())
        autoStopRunnable = Runnable {
            speechRecognizer?.stopListening()
        }
        autoStopHandler?.postDelayed(autoStopRunnable!!, timeout.toLong())
    }

    private fun cancelAutoStop() {
        autoStopRunnable?.let { autoStopHandler?.removeCallbacks(it) }
        autoStopHandler = null
        autoStopRunnable = null
    }
}
