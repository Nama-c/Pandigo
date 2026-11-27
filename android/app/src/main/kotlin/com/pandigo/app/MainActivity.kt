package com.pandigo.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity : exigée par local_auth pour la biométrie et le
// code de l'appareil (ADR-0012).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Canal pandigo/platform : réglages de Pandigo dans le système (micro
        // refusé, D-53) et reconnaissance du français sur l'appareil (D-52).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pandigo/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openAppSettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null),
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                        result.success(null)
                    }
                    "onDeviceSpeech" -> onDeviceSpeech(call.arguments as? String ?: "fr", result)
                    else -> result.notImplemented()
                }
            }
    }

    /// Reconnaissance strictement locale du français : seulement à partir
    /// d'Android 13 (API 33), où le système dit quelles langues sont
    /// installées sur l'appareil. En dessous, rien ne le garantit (D-52).
    private fun onDeviceSpeech(language: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 ||
            !SpeechRecognizer.isOnDeviceRecognitionAvailable(this)
        ) {
            result.success(mapOf("available" to false, "sdk" to Build.VERSION.SDK_INT))
            return
        }
        val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        var answered = false
        recognizer.checkRecognitionSupport(
            intent,
            mainExecutor,
            object : RecognitionSupportCallback {
                override fun onSupportResult(support: RecognitionSupport) {
                    if (answered) return
                    answered = true
                    val installed = support.installedOnDeviceLanguages
                    result.success(
                        mapOf(
                            "available" to installed.any { it.startsWith(language) },
                            "sdk" to Build.VERSION.SDK_INT,
                            "installed" to installed,
                            "supported" to support.supportedOnDeviceLanguages,
                        ),
                    )
                    recognizer.destroy()
                }

                override fun onError(error: Int) {
                    if (answered) return
                    answered = true
                    result.success(
                        mapOf("available" to false, "sdk" to Build.VERSION.SDK_INT, "error" to error),
                    )
                    recognizer.destroy()
                }
            },
        )
    }
}
