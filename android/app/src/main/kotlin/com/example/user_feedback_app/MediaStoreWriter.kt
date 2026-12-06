package com.example.user_feedback_app

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.File
import java.io.FileOutputStream
import java.io.IOException

object MediaStoreWriter {
    fun saveToDownloads(
        context: Context,
        fileName: String,
        mimeType: String,
        sourcePath: String?,
        bytes: ByteArray?,
        subFolder: String,
        onProgress: ((Double) -> Unit)? = null
    ): Map<String, String> {
        val neededBytes = bytes?.size?.toLong()
            ?: sourcePath?.let { File(it).length() }
            ?: 0L
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return saveWithMediaStore(
                context, fileName, mimeType, sourcePath, bytes, subFolder, neededBytes, onProgress
            )
        }
        return saveLegacyDownloads(
            context, fileName, mimeType, sourcePath, bytes, subFolder, neededBytes, onProgress
        )
    }

    private fun saveWithMediaStore(
        context: Context,
        fileName: String,
        mimeType: String,
        sourcePath: String?,
        bytes: ByteArray?,
        subFolder: String,
        neededBytes: Long,
        onProgress: ((Double) -> Unit)?
    ): Map<String, String> {
        MediaStoreIo.ensureSpace(context.filesDir, neededBytes)
        val relativePath = if (subFolder.isNotEmpty()) {
            "${Environment.DIRECTORY_DOWNLOADS}/$subFolder"
        } else {
            Environment.DIRECTORY_DOWNLOADS
        }
        val resolver = context.contentResolver
        var candidateName = fileName
        var uri: Uri? = null

        for (attempt in 0..10) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, candidateName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            if (uri != null) break
            candidateName = MediaStoreIo.suffixFileName(fileName, attempt + 1)
        }
        val targetUri = uri ?: throw IllegalStateException("Failed to create MediaStore record")

        try {
            resolver.openOutputStream(targetUri)?.use { out ->
                MediaStoreIo.writeContent(out, sourcePath, bytes, neededBytes, onProgress)
            } ?: throw IllegalStateException("Unable to open MediaStore output stream")

            val publish = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
            resolver.update(targetUri, publish, null, null)
        } catch (e: IOException) {
            resolver.delete(targetUri, null, null)
            if (MediaStoreIo.isNoSpaceError(e)) {
                throw InsufficientStorageException("Not enough storage space to save file.")
            }
            throw e
        } catch (e: Exception) {
            resolver.delete(targetUri, null, null)
            throw e
        }

        return mapOf("uri" to targetUri.toString(), "displayPath" to "$relativePath/$candidateName")
    }

    @Suppress("DEPRECATION")
    private fun saveLegacyDownloads(
        context: Context,
        fileName: String,
        mimeType: String,
        sourcePath: String?,
        bytes: ByteArray?,
        subFolder: String,
        neededBytes: Long,
        onProgress: ((Double) -> Unit)?
    ): Map<String, String> {
        val publicDownloads = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS
        )
        val baseDir = if (publicDownloads != null && (publicDownloads.exists() || publicDownloads.mkdirs())) {
            publicDownloads
        } else {
            throw SecurityException("Storage permission denied or Downloads directory unavailable")
        }
        val targetDir = if (subFolder.isNotEmpty()) File(baseDir, subFolder) else baseDir
        if (!targetDir.exists() && !targetDir.mkdirs()) {
            throw IOException("Unable to create Downloads/$subFolder directory")
        }
        MediaStoreIo.ensureSpace(targetDir, neededBytes)

        var candidate = File(targetDir, fileName)
        var counter = 1
        while (candidate.exists()) {
            candidate = File(targetDir, MediaStoreIo.suffixFileName(fileName, counter++))
        }

        try {
            FileOutputStream(candidate).use { out ->
                MediaStoreIo.writeContent(out, sourcePath, bytes, neededBytes, onProgress)
            }
        } catch (e: IOException) {
            candidate.delete()
            if (MediaStoreIo.isNoSpaceError(e)) {
                throw InsufficientStorageException("Not enough storage space to save file.")
            }
            throw e
        }

        MediaScannerConnection.scanFile(
            context, arrayOf(candidate.absolutePath), arrayOf(mimeType), null
        )
        val display = if (subFolder.isNotEmpty()) {
            "${Environment.DIRECTORY_DOWNLOADS}/$subFolder/${candidate.name}"
        } else {
            "${Environment.DIRECTORY_DOWNLOADS}/${candidate.name}"
        }
        return mapOf("uri" to Uri.fromFile(candidate).toString(), "displayPath" to display)
    }
}
