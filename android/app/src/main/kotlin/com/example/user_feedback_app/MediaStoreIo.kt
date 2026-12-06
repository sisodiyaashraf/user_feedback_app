package com.example.user_feedback_app

import android.os.StatFs
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.io.OutputStream

class InsufficientStorageException(message: String) : IOException(message)

object MediaStoreIo {
    fun ensureSpace(dir: File?, neededBytes: Long) {
        if (dir == null || neededBytes <= 0L) return
        try {
            val stats = StatFs(dir.absolutePath)
            if (stats.availableBytes < neededBytes + 65536L) {
                throw InsufficientStorageException("Not enough storage space to save file.")
            }
        } catch (e: InsufficientStorageException) {
            throw e
        } catch (_: Exception) {
        }
    }

    fun writeContent(
        out: OutputStream,
        sourcePath: String?,
        bytes: ByteArray?,
        totalBytes: Long,
        onProgress: ((Double) -> Unit)?
    ) {
        if (bytes != null) {
            out.write(bytes)
            onProgress?.invoke(1.0)
            return
        }
        if (sourcePath == null) return
        val buffer = ByteArray(16384)
        var copied = 0L
        var lastPct = -1
        FileInputStream(File(sourcePath)).use { input ->
            while (true) {
                val read = input.read(buffer)
                if (read == -1) break
                out.write(buffer, 0, read)
                copied += read
                if (onProgress != null && totalBytes > 0L) {
                    val pct = ((copied * 100) / totalBytes).toInt().coerceIn(0, 100)
                    if (pct >= lastPct + 5 || pct == 100) {
                        lastPct = pct
                        onProgress(pct / 100.0)
                    }
                }
            }
        }
    }

    fun suffixFileName(name: String, index: Int): String {
        val dot = name.lastIndexOf('.')
        return if (dot > 0) "${name.substring(0, dot)}_$index${name.substring(dot)}" else "${name}_$index"
    }

    fun isNoSpaceError(e: IOException): Boolean {
        val msg = e.message?.lowercase() ?: return false
        return msg.contains("enospc") || msg.contains("no space") || msg.contains("disk full")
    }
}
