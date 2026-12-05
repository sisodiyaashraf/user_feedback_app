package com.example.user_feedback_app

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.example.user_feedback_app/media_store"
    private val executor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "saveToDownloads") {
                    handleSaveToDownloads(call, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun handleSaveToDownloads(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")
        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
        val sourcePath = call.argument<String>("sourcePath")
        val bytes = call.argument<ByteArray>("bytes")
        val subFolder = call.argument<String>("subFolder") ?: ""

        if (fileName.isNullOrBlank() || (sourcePath.isNullOrBlank() && bytes == null)) {
            result.error("invalid_args", "Missing fileName or file content", null)
            return
        }

        executor.execute {
            try {
                val saved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    saveWithMediaStore(fileName, mimeType, sourcePath, bytes, subFolder)
                } else {
                    saveLegacyDownloads(fileName, mimeType, sourcePath, bytes, subFolder)
                }
                runOnUiThread { result.success(saved) }
            } catch (e: SecurityException) {
                runOnUiThread {
                    result.error("permission_denied", e.message ?: "Storage permission denied", null)
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("save_failed", e.message ?: "Unable to save file", null)
                }
            }
        }
    }

    private fun saveWithMediaStore(
        fileName: String,
        mimeType: String,
        sourcePath: String?,
        bytes: ByteArray?,
        subFolder: String
    ): Map<String, String> {
        val relativePath = if (subFolder.isNotEmpty()) {
            "${Environment.DIRECTORY_DOWNLOADS}/$subFolder"
        } else {
            Environment.DIRECTORY_DOWNLOADS
        }

        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }

        val resolver = applicationContext.contentResolver
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IllegalStateException("Failed to create MediaStore record")

        try {
            resolver.openOutputStream(uri)?.use { out ->
                if (bytes != null) {
                    out.write(bytes)
                } else if (sourcePath != null) {
                    FileInputStream(File(sourcePath)).use { input ->
                        input.copyTo(out, bufferSize = 8192)
                    }
                }
            } ?: throw IllegalStateException("Unable to open MediaStore output stream")

            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }

        return mapOf(
            "uri" to uri.toString(),
            "displayPath" to "$relativePath/$fileName"
        )
    }

    @Suppress("DEPRECATION")
    private fun saveLegacyDownloads(
        fileName: String,
        mimeType: String,
        sourcePath: String?,
        bytes: ByteArray?,
        subFolder: String
    ): Map<String, String> {
        val publicDownloads = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS
        )
        val baseDir = if (publicDownloads != null && (publicDownloads.exists() || publicDownloads.mkdirs())) {
            publicDownloads
        } else {
            getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
        }
        val targetDir = if (subFolder.isNotEmpty()) File(baseDir, subFolder) else baseDir
        if (!targetDir.exists()) targetDir.mkdirs()

        val targetFile = File(targetDir, fileName)
        FileOutputStream(targetFile).use { out ->
            if (bytes != null) {
                out.write(bytes)
            } else if (sourcePath != null) {
                FileInputStream(File(sourcePath)).use { input ->
                    input.copyTo(out, bufferSize = 8192)
                }
            }
        }

        MediaScannerConnection.scanFile(
            applicationContext,
            arrayOf(targetFile.absolutePath),
            arrayOf(mimeType),
            null
        )

        return mapOf(
            "uri" to Uri.fromFile(targetFile).toString(),
            "displayPath" to targetFile.absolutePath
        )
    }
}
