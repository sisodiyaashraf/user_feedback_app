package com.example.user_feedback_app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService

class CameraCaptureHelper(
    private val activity: Activity,
    private val executor: ExecutorService
) {
    companion object {
        const val CAMERA_PERM_CODE = 9002
        const val CAMERA_IN_APP_CODE = 9003
        const val CAMERA_SYSTEM_CODE = 9004
        private const val PREFS_NAME = "feedback_hub_camera_prefs"
        private const val KEY_RECOVERED_PATH = "recovered_camera_path"
    }

    private var pendingResult: MethodChannel.Result? = null
    private var launchActive = false

    private fun prefs() = activity.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun startCapture(result: MethodChannel.Result) {
        if (launchActive && pendingResult != null) {
            result.error("already_active", "Camera capture is already open", null)
            return
        }
        val granted = ContextCompat.checkSelfPermission(activity, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        if (!granted) {
            pendingResult = result
            ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.CAMERA), CAMERA_PERM_CODE)
            return
        }
        launchInAppCamera(result)
    }

    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != CAMERA_PERM_CODE) return false
        val result = pendingResult
        pendingResult = null
        if (result == null) return true
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            launchInAppCamera(result)
        } else {
            val permanent = !ActivityCompat.shouldShowRequestPermissionRationale(activity, Manifest.permission.CAMERA)
            val msg = if (permanent) {
                "Camera permission was permanently denied. Enable it in Settings."
            } else {
                "Camera permission was denied."
            }
            result.error("camera_access_denied", msg, null)
        }
        return true
    }

    private fun launchInAppCamera(result: MethodChannel.Result) {
        prefs().edit().remove(KEY_RECOVERED_PATH).apply()
        try {
            pendingResult = result
            launchActive = true
            activity.startActivityForResult(Intent(activity, CameraCaptureActivity::class.java), CAMERA_IN_APP_CODE)
        } catch (_: Exception) {
            launchSystemFallback(result)
        }
    }

    private fun launchSystemFallback(result: MethodChannel.Result) {
        SystemCameraFallback.launch(
            activity = activity,
            requestCode = CAMERA_SYSTEM_CODE,
            result = result,
            onStarted = { pendingResult = result; launchActive = true },
            onFailed = { pendingResult = null; launchActive = false }
        )
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != CAMERA_IN_APP_CODE && requestCode != CAMERA_SYSTEM_CODE) return false
        launchActive = false
        val result = pendingResult
        pendingResult = null
        if (requestCode == CAMERA_IN_APP_CODE) return handleInAppResult(resultCode, data, result)

        val pendingUri = SystemCameraFallback.consumeStoredUri(activity)
        executor.execute {
            val savedPath = SystemCameraFallback.resolveCaptured(activity, pendingUri, resultCode, data)
            if (pendingUri != null) SystemCameraFallback.deleteUriQuietly(activity, pendingUri)
            if (savedPath != null && result == null) {
                prefs().edit().putString(KEY_RECOVERED_PATH, savedPath).commit()
            }
            activity.runOnUiThread { deliverResult(savedPath, resultCode, result) }
        }
        return true
    }

    private fun handleInAppResult(resultCode: Int, data: Intent?, result: MethodChannel.Result?): Boolean {
        if (resultCode == CameraCaptureActivity.RESULT_FALLBACK_SYSTEM) {
            if (result != null) launchSystemFallback(result)
            return true
        }
        val path = if (resultCode == Activity.RESULT_OK) {
            data?.getStringExtra(CameraCaptureActivity.EXTRA_CAPTURED_PATH)
        } else null
        val validPath = if (!path.isNullOrBlank() && File(path).let { it.exists() && it.length() > 0L }) path else null
        if (validPath != null && result == null) {
            prefs().edit().putString(KEY_RECOVERED_PATH, validPath).apply()
        } else {
            deliverResult(validPath, resultCode, result)
        }
        return true
    }

    private fun deliverResult(savedPath: String?, resultCode: Int, result: MethodChannel.Result?) {
        when {
            savedPath != null -> result?.success(mapOf("path" to savedPath))
            resultCode == Activity.RESULT_CANCELED -> result?.success(mapOf("canceled" to true))
            else -> result?.error("empty_capture", "Camera did not save a valid photo. Please try again.", null)
        }
    }

    fun consumeLostCapture(): String? {
        val recovered = prefs().getString(KEY_RECOVERED_PATH, null)
        if (!recovered.isNullOrBlank()) {
            prefs().edit().remove(KEY_RECOVERED_PATH).apply()
            val file = File(recovered)
            if (file.exists() && file.length() > 0L) return file.absolutePath
        }
        if (launchActive) return null
        val pendingUri = SystemCameraFallback.consumeStoredUri(activity) ?: return null
        val path = CameraImageProcessor.copyAndScaleFromUri(activity.applicationContext, pendingUri)
        SystemCameraFallback.deleteUriQuietly(activity, pendingUri)
        return path
    }
}
