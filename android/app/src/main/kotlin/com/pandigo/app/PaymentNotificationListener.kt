package com.pandigo.app

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.security.MessageDigest

/// Détection des paiements (étape 14, §3.20). Le service ne garde que les
/// notifications des applications de paiement mobile de la liste D-58,
/// et seulement quand l'utilisateur a activé la détection (E24). Elles
/// attendent dans les préférences privées de Pandigo (exclues des
/// sauvegardes, D-04) jusqu'à la prochaine ouverture, où Pandigo en tire les
/// suggestions et vide la file : le texte n'est jamais enregistré en base.
class PaymentNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        PaymentNotificationQueue.offer(applicationContext, sbn)
    }
}

object PaymentNotificationQueue {
    /// Même liste que `supportedPaymentPackages` (payment_notification.dart).
    private val packages = setOf(
        "com.wave.personal",
        "com.orange.orangemoneyafrique",
        "com.orange.mobile.orangemoney",
        "com.orange.myorange.osn",
        "com.djamo.app",
    )

    private const val PREFS = "pandigo_payment_detection"
    private const val ENABLED = "enabled"
    private const val QUEUE = "queue"
    private const val SEEN = "seen"
    private const val MAX_QUEUE = 50
    private const val MAX_SEEN = 200

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun hasAccess(context: Context): Boolean {
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        val component = ComponentName(context, PaymentNotificationListener::class.java)
        return enabled.split(':').any {
            ComponentName.unflattenFromString(it) == component
        }
    }

    @Synchronized
    fun setListening(context: Context, listening: Boolean) {
        val editor = prefs(context).edit().putBoolean(ENABLED, listening)
        if (!listening) editor.remove(QUEUE)
        editor.apply()
        if (listening) {
            NotificationListenerService.requestRebind(
                ComponentName(context, PaymentNotificationListener::class.java),
            )
        }
    }

    @Synchronized
    fun offer(context: Context, sbn: StatusBarNotification) {
        val store = prefs(context)
        if (!store.getBoolean(ENABLED, false)) return
        if (sbn.packageName !in packages) return
        val notification = sbn.notification ?: return
        if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = (
            extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
                ?: extras.getCharSequence(Notification.EXTRA_TEXT)
            )?.toString() ?: ""
        if (text.isBlank()) return
        // Une notification mise à jour garde sa clé : l'empreinte du texte
        // la distingue ; la même n'est gardée qu'une fois (D-59).
        val key = sha256("${sbn.key}|$title|$text")
        val seen = JSONArray(store.getString(SEEN, "[]"))
        for (i in 0 until seen.length()) {
            if (seen.getString(i) == key) return
        }
        seen.put(key)
        while (seen.length() > MAX_SEEN) seen.remove(0)
        val queue = JSONArray(store.getString(QUEUE, "[]"))
        queue.put(
            JSONObject()
                .put("key", key)
                .put("package", sbn.packageName)
                .put("postedAt", sbn.postTime)
                .put("title", title)
                .put("text", text),
        )
        while (queue.length() > MAX_QUEUE) queue.remove(0)
        store.edit().putString(SEEN, seen.toString()).putString(QUEUE, queue.toString()).apply()
    }

    /// Notifications en attente ; la file est vidée.
    @Synchronized
    fun drain(context: Context): List<Map<String, Any>> {
        val store = prefs(context)
        val queue = JSONArray(store.getString(QUEUE, "[]"))
        store.edit().remove(QUEUE).apply()
        return (0 until queue.length()).map { i ->
            val item = queue.getJSONObject(i)
            mapOf(
                "key" to item.getString("key"),
                "package" to item.getString("package"),
                "postedAt" to item.getLong("postedAt"),
                "title" to item.optString("title"),
                "text" to item.optString("text"),
            )
        }
    }

    private fun sha256(value: String): String =
        MessageDigest.getInstance("SHA-256")
            .digest(value.toByteArray())
            .take(16)
            .joinToString("") { "%02x".format(it) }
}
