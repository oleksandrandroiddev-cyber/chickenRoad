package com.cluckchick.rom

import io.flutter.plugin.common.MethodChannel

object Pir {
    @Volatile
    var chn: MethodChannel? = null

    @Volatile
    var sid: String? = null

    fun put(sendId: String?) {
        val clean = sendId?.trim().orEmpty()
        if (clean.isEmpty()) {
            return
        }
        sid = clean
    }

    fun get(): String? {
        val value = sid
        sid = null
        return value
    }

    fun emt(sendId: String?) {
        val clean = sendId?.trim().orEmpty()
        if (clean.isEmpty()) {
            return
        }
        put(clean)
        chn?.invokeMethod("m1", mapOf("sendid" to clean))
    }
}
