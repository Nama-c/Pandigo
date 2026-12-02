package com.pandigo.app

import android.content.ComponentName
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
    /// Réponse de `requestAccess`, rendue au retour du réglage du système.
    private var accessResult: MethodChannel.Result? = null

    // Ouvrir l'application, par la notification ou non, retire la
    // notification « Paiement détecté ».
    override fun onResume() {
        super.onResume()
        PaymentNotificationQueue.dismissNotice(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Canal pandigo/payment_detection : détection des paiements (§3.20).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pandigo/payment_detection")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasAccess" -> result.success(PaymentNotificationQueue.hasAccess(this))
                    "requestAccess" -> requestNotificationAccess(result)
                    "setListening" -> {
                        PaymentNotificationQueue.setListening(this, call.arguments == true)
                        result.success(null)
                    }
                    "drain" -> result.success(PaymentNotificationQueue.drain(this))
                    "setNotices" -> {
                        val args = call.arguments as? Map<*, *>
                        PaymentNotificationQueue.setNotices(
                            this,
                            args?.get("enabled") == true,
                            args?.get("title") as? String,
                            args?.get("body") as? String,
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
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
                    "openUrl" -> {
                        val url = call.arguments as? String
                        val opened = url != null && url.startsWith("https://") && try {
                            startActivity(
                                Intent(Intent.ACTION_VIEW, Uri.parse(url))
                                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                            )
                            true
                        } catch (_: android.content.ActivityNotFoundException) {
                            false
                        }
                        result.success(opened)
                    }
                    "onDeviceSpeech" -> onDeviceSpeech(call.arguments as? String ?: "fr", result)
                    else -> result.notImplemented()
                }
            }
    }

    /// Ouvre l'accès aux notifications (directement sur Pandigo à partir
    /// d'Android 11) et répond au retour de l'utilisateur, accès obtenu ou non.
    private fun requestNotificationAccess(result: MethodChannel.Result) {
        accessResult?.success(PaymentNotificationQueue.hasAccess(this))
        accessResult = result
        val intent = if (Build.VERSION.SDK_INT >= 30) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                ComponentName(this, PaymentNotificationListener::class.java).flattenToString(),
            )
        } else {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, NOTIFICATION_ACCESS_REQUEST)
        } catch (e: Exception) {
            @Suppress("DEPRECATION")
            startActivityForResult(
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS),
                NOTIFICATION_ACCESS_REQUEST,
            )
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == NOTIFICATION_ACCESS_REQUEST) {
            accessResult?.success(PaymentNotificationQueue.hasAccess(this))
            accessResult = null
        }
    }

    companion object {
        private const val NOTIFICATION_ACCESS_REQUEST = 4242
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
