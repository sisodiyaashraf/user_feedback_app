package com.example.user_feedback_app

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest

object EnvInfoHelper {
    private const val ASSIGNMENT_SHA1 =
        "65:84:3E:73:FB:CD:C3:EC:E3:4A:60:45:74:2A:7C:35:35:CD:27:3E"

    fun getSignedBuildType(context: Context): String {
        val isDebuggable =
            (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        val mode = if (isDebuggable) "debug" else "release"
        val sha1 = readSigningSha1(context) ?: return "unknown-$mode"
        val keyKind = if (sha1 == ASSIGNMENT_SHA1) "assignment" else "local"
        return "$keyKind-$mode"
    }

    @Suppress("DEPRECATION")
    private fun readSigningSha1(context: Context): String? {
        return try {
            val pm = context.packageManager
            val certBytes = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = pm.getPackageInfo(
                    context.packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES
                )
                val signers = info.signingInfo?.apkContentsSigners
                if (signers != null && signers.isNotEmpty()) {
                    signers[0].toByteArray()
                } else {
                    null
                }
            } else {
                val info = pm.getPackageInfo(
                    context.packageName,
                    PackageManager.GET_SIGNATURES
                )
                val sigs = info.signatures
                if (sigs != null && sigs.isNotEmpty()) {
                    sigs[0].toByteArray()
                } else {
                    null
                }
            }
            certBytes?.let { sha1Hex(it) }
        } catch (_: Exception) {
            null
        }
    }

    private fun sha1Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-1").digest(bytes)
        return digest.joinToString(":") { "%02X".format(it) }
    }
}
