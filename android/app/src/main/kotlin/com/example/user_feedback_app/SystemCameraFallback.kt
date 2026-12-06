package com.example.user_feedback_app

import android.app.Activity
import android.content.ClipData
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.plugin.common.MethodChannel

object SystemCameraFallback {
    private const val PREFS_NAME = "feedback_hub_camera_prefs"
    private const val KEY_PENDING_URI = "pending_camera_uri"

    fun launch(
        activity: Activity,
        requestCode: Int,
        result: MethodChannel.Result,
        onStarted: () -> Unit,
        onFailed: () -> Unit
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            onFailed()
            result.success(mapOf("unsupported" to true))
            return
        }
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        if (intent.resolveActivity(activity.packageManager) == null) {
            onFailed()
            result.error("no_camera", "No camera app found on this device.", null)
            return
        }
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "fb_cam_${System.currentTimeMillis()}.jpg")
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/FeedbackHub")
        }
        val collection = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val outputUri = try { activity.contentResolver.insert(collection, values) } catch (_: Exception) { null }
        if (outputUri == null) {
            onFailed()
            result.error("camera_uri_failed", "Could not prepare storage for photo.", null)
            return
        }
        prefs(activity).edit().putString(KEY_PENDING_URI, outputUri.toString()).apply()
        intent.putExtra(MediaStore.EXTRA_OUTPUT, outputUri)
        intent.clipData = ClipData.newUri(activity.contentResolver, "Photo", outputUri)
        intent.addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        try {
            onStarted()
            activity.startActivityForResult(intent, requestCode)
        } catch (e: Exception) {
            onFailed()
            deleteUriQuietly(activity, outputUri)
            prefs(activity).edit().remove(KEY_PENDING_URI).apply()
            result.error("camera_launch_failed", e.message ?: "Unable to open camera", null)
        }
    }

    fun resolveCaptured(activity: Activity, pendingUri: Uri?, resultCode: Int, data: Intent?): String? {
        val ctx = activity.applicationContext
        if (pendingUri != null) CameraImageProcessor.copyAndScaleFromUri(ctx, pendingUri)?.let { return it }
        if (resultCode != Activity.RESULT_OK) return null
        data?.data?.let { CameraImageProcessor.copyAndScaleFromUri(ctx, it)?.let { path -> return path } }
        @Suppress("DEPRECATION")
        val thumb = data?.extras?.get("data") as? Bitmap
        return thumb?.let { CameraImageProcessor.saveBitmap(ctx, it) }
    }

    fun consumeStoredUri(activity: Activity): Uri? {
        val raw = prefs(activity).getString(KEY_PENDING_URI, null) ?: return null
        prefs(activity).edit().remove(KEY_PENDING_URI).apply()
        return try { Uri.parse(raw) } catch (_: Exception) { null }
    }

    fun deleteUriQuietly(activity: Activity, uri: Uri) {
        try { activity.contentResolver.delete(uri, null, null) } catch (_: Exception) {}
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
