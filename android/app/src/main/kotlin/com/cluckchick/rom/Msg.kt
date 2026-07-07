package com.cluckchick.rom

import android.app.ActivityManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

class Msg : FirebaseMessagingService() {
    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        super.onMessageReceived(remoteMessage)

        val data = remoteMessage.data
        if (data.isEmpty()) {
            return
        }

        val sendId = sid(data)
        if (bst(data)) {
            return
        }

        if (sendId.isNullOrEmpty()) {
            return
        }

        if (fgd()) {
            return
        }

        ntf(remoteMessage, sendId)
    }

    private fun ntf(remoteMessage: RemoteMessage, sendId: String) {
        val intent = Intent(this, Fsh::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra("sendid", sendId)
        }

        var pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            pendingFlags = pendingFlags or PendingIntent.FLAG_IMMUTABLE
        }

        val pendingIntent = PendingIntent.getActivity(
            this,
            sendId.hashCode(),
            intent,
            pendingFlags,
        )

        var title = remoteMessage.notification?.title?.trim().orEmpty()
        var body = remoteMessage.notification?.body?.trim().orEmpty()
        if (title.isEmpty()) {
            title = applicationInfo.loadLabel(packageManager).toString()
        }

        val notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                C0,
                C1,
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            notificationManager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(this, C0)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setContentIntent(pendingIntent)
            .build()

        notificationManager.notify(sendId.hashCode(), notification)
    }

    private fun fgd(): Boolean {
        val activityManager =
            getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return false
        val packageName = packageName
        return activityManager.runningAppProcesses?.any { process ->
            process.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND &&
                process.processName == packageName
        } == true
    }

    private fun sid(data: Map<String, String>): String? {
        for (key in S0) {
            val value = data[key]?.trim().orEmpty()
            if (value.isNotEmpty()) {
                return value
            }
        }
        return null
    }

    private fun bst(data: Map<String, String>): Boolean {
        if (!sid(data).isNullOrEmpty()) {
            return false
        }

        val deliveryKind = data["y0t"]?.trim().orEmpty().lowercase()
        if (deliveryKind == "b0") {
            return true
        }

        val sessionRef = data["x9p"]?.trim().orEmpty()
        if (sessionRef.isEmpty()) {
            return false
        }

        return L0.any { key ->
            data[key]?.trim().orEmpty().isNotEmpty()
        }
    }

    companion object {
        private const val C0 = "c0"
        private const val C1 = "Cluck Lane"

        private val S0 = listOf("sendid", "sendId", "send_id")
        private val L0 = listOf(
            "y0a",
            "y0b",
            "y0c",
            "y0d",
            "y0e",
            "y0f",
            "y0g",
        )
    }
}
