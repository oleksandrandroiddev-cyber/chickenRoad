package com.cluckchick.rom

import android.content.Context
import android.content.Intent
import android.os.Bundle
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import com.google.android.gms.tasks.Tasks
import com.google.firebase.FirebaseApp
import com.google.firebase.installations.FirebaseInstallations
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class Fsh : FlutterActivity() {
    companion object {
        private const val CHN = "a.b/c"

        init {
            System.loadLibrary("cfx")
        }
    }

    private external fun i0(context: Context)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        i0(applicationContext)
        sid(intent)?.let { Pir.put(it) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Pir.chn = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHN,
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "m0" -> {
                        result.success(Pir.get())
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        hpi(intent, emt = true)
    }

    private fun hpi(intent: Intent?, emt: Boolean) {
        val sendId = sid(intent) ?: return
        if (emt) {
            Pir.emt(sendId)
        } else {
            Pir.put(sendId)
        }
    }

    private fun sid(intent: Intent?): String? {
        val raw = intent?.getStringExtra("sendid")?.trim().orEmpty()
        return raw.ifEmpty { null }
    }
}

object Ntv {
    @Volatile
    private var lastInstallReferrerStatus = "n0"

    @JvmStatic
    fun v1(context: Context): String {
        val latch = CountDownLatch(1)
        var value = ""
        var client: InstallReferrerClient? = null
        var status = "s0"

        return try {
            client = InstallReferrerClient.newBuilder(context.applicationContext).build()
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    try {
                        status = when (responseCode) {
                            InstallReferrerClient.InstallReferrerResponse.OK -> {
                                value = client.installReferrer.installReferrer.orEmpty()
                                if (value.isEmpty()) "o0" else "o1"
                            }
                            InstallReferrerClient.InstallReferrerResponse.FEATURE_NOT_SUPPORTED ->
                                "r1"
                            InstallReferrerClient.InstallReferrerResponse.SERVICE_UNAVAILABLE ->
                                "r2"
                            InstallReferrerClient.InstallReferrerResponse.DEVELOPER_ERROR ->
                                "r3"
                            else -> "r$responseCode"
                        }
                    } catch (error: Throwable) {
                        value = ""
                        status = "e0"
                    } finally {
                        latch.countDown()
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    status = "d0"
                    latch.countDown()
                }
            })
            if (!latch.await(5, TimeUnit.SECONDS)) {
                status = "t0"
            }
            lastInstallReferrerStatus = status
            value
        } catch (error: Throwable) {
            lastInstallReferrerStatus = "e1"
            ""
        } finally {
            try {
                client?.endConnection()
            } catch (_: Throwable) {
            }
        }
    }

    @JvmStatic
    fun v2(context: Context): String {
        if (lastInstallReferrerStatus == "n0") {
            v1(context)
        }
        return lastInstallReferrerStatus
    }

    private fun ensureFirebase(context: Context): Boolean {
        return try {
            val appContext = context.applicationContext
            if (FirebaseApp.getApps(appContext).isEmpty()) {
                FirebaseApp.initializeApp(appContext)
            }
            FirebaseApp.getApps(appContext).isNotEmpty()
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun v0(context: Context, fallback: String): String {
        if (!ensureFirebase(context)) {
            return fallback
        }

        return try {
            Tasks.await(FirebaseInstallations.getInstance().id, 5, TimeUnit.SECONDS)
                ?.trim()
                ?.takeIf { it.isNotEmpty() }
                ?: fallback
        } catch (_: Throwable) {
            fallback
        }
    }

    @JvmStatic
    fun v3(context: Context): String {
        if (!ensureFirebase(context)) {
            return ""
        }

        return try {
            Tasks.await(FirebaseMessaging.getInstance().token, 8, TimeUnit.SECONDS)
                ?.trim()
                .orEmpty()
        } catch (_: Throwable) {
            ""
        }
    }
}
