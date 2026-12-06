package com.example.user_feedback_app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import java.io.File
import java.io.FileOutputStream
import kotlin.math.max

object CameraImageProcessor {
    private const val MAX_DIM = 1920
    private const val JPEG_QUALITY = 85

    fun copyAndScaleFromUri(context: Context, uri: Uri): String? {
        val rawFile = File(context.cacheDir, "cam_raw_${System.currentTimeMillis()}.jpg")
        try {
            val copied = context.contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(rawFile).use { output ->
                    val buffer = ByteArray(16 * 1024)
                    var total = 0L
                    while (true) {
                        val read = input.read(buffer)
                        if (read <= 0) break
                        output.write(buffer, 0, read)
                        total += read
                    }
                    total
                }
            } ?: 0L
            if (copied <= 0L || !rawFile.exists() || rawFile.length() <= 0L) {
                return null
            }
            return transcodeFile(context, rawFile)
        } catch (_: Exception) {
            return null
        } finally {
            rawFile.delete()
        }
    }

    fun saveBitmap(context: Context, bitmap: Bitmap): String? {
        val scaled = scaleBitmapIfNeeded(bitmap)
        val outFile = File(context.cacheDir, "cam_cap_${System.currentTimeMillis()}.jpg")
        return try {
            FileOutputStream(outFile).use { out ->
                scaled.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, out)
            }
            if (scaled !== bitmap) scaled.recycle()
            if (outFile.length() > 0L) outFile.absolutePath else null
        } catch (_: Exception) {
            outFile.delete()
            null
        }
    }

    fun transcodeFile(context: Context, rawFile: File): String? {
        val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(rawFile.absolutePath, opts)
        if (opts.outWidth <= 0 || opts.outHeight <= 0) return null

        val decodeOpts = BitmapFactory.Options().apply {
            inSampleSize = computeSampleSize(opts.outWidth, opts.outHeight)
        }
        val decoded = BitmapFactory.decodeFile(rawFile.absolutePath, decodeOpts) ?: return null
        val oriented = applyExifOrientation(rawFile, decoded)
        if (oriented !== decoded) decoded.recycle()
        val finalBmp = scaleBitmapIfNeeded(oriented)
        if (finalBmp !== oriented) oriented.recycle()

        val outFile = File(context.cacheDir, "cam_cap_${System.currentTimeMillis()}.jpg")
        return try {
            FileOutputStream(outFile).use { out ->
                finalBmp.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, out)
            }
            finalBmp.recycle()
            if (outFile.length() > 0L) outFile.absolutePath else null
        } catch (_: Exception) {
            finalBmp.recycle()
            outFile.delete()
            null
        }
    }

    private fun computeSampleSize(width: Int, height: Int): Int {
        var sample = 1
        val largest = max(width, height)
        while (largest / sample > MAX_DIM * 2) {
            sample *= 2
        }
        return sample
    }

    private fun scaleBitmapIfNeeded(src: Bitmap): Bitmap {
        val maxSide = max(src.width, src.height)
        if (maxSide <= MAX_DIM) return src
        val ratio = MAX_DIM.toFloat() / maxSide.toFloat()
        val targetW = (src.width * ratio).toInt().coerceAtLeast(1)
        val targetH = (src.height * ratio).toInt().coerceAtLeast(1)
        return Bitmap.createScaledBitmap(src, targetW, targetH, true)
    }

    private fun applyExifOrientation(file: File, bitmap: Bitmap): Bitmap {
        val orientation = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                ExifInterface(file.absolutePath).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION,
                    ExifInterface.ORIENTATION_NORMAL
                )
            } else {
                ExifInterface.ORIENTATION_NORMAL
            }
        } catch (_: Exception) {
            ExifInterface.ORIENTATION_NORMAL
        }
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            else -> return bitmap
        }
        return try {
            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        } catch (_: Exception) {
            bitmap
        }
    }
}
