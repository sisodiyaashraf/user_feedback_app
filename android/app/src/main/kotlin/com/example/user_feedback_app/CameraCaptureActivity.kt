package com.example.user_feedback_app

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import java.io.File
import java.util.concurrent.Executors

class CameraCaptureActivity : FragmentActivity() {
    companion object {
        const val EXTRA_CAPTURED_PATH = "captured_path"
        const val RESULT_FALLBACK_SYSTEM = Activity.RESULT_FIRST_USER + 1
    }

    private lateinit var ui: CameraOverlayViews
    private val mainHandler = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private var cameraProvider: ProcessCameraProvider? = null
    private var imageCapture: ImageCapture? = null
    private var useFrontCamera = false
    private var flashMode = ImageCapture.FLASH_MODE_AUTO
    private var isCapturing = false
    private var capturedPath: String? = null
    private var timeoutRunnable: Runnable? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val perm = ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
        if (perm != PackageManager.PERMISSION_GRANTED) { finishResult(Activity.RESULT_CANCELED); return }
        ui = CameraOverlayBuilder.build(
            this,
            onClose = { finishResult(Activity.RESULT_CANCELED) },
            onFlash = { cycleFlash() },
            onSwitch = { if (!isCapturing) { useFrontCamera = !useFrontCamera; bindUseCases() } },
            onShutter = { capturePhoto() },
            onRetake = { toggleConfirmUi(null) },
            onUsePhoto = { capturedPath?.let { p -> finishResult(Activity.RESULT_OK, Intent().putExtra(EXTRA_CAPTURED_PATH, p)) } }
        )
        setContentView(ui.root)
        ProcessCameraProvider.getInstance(this).also { future ->
            future.addListener({
                try { cameraProvider = future.get(); bindUseCases() } catch (_: Exception) { finishResult(RESULT_FALLBACK_SYSTEM) }
            }, ContextCompat.getMainExecutor(this))
        }
    }

    private fun finishResult(code: Int, data: Intent? = null) {
        if (code != Activity.RESULT_OK) capturedPath?.let { File(it).delete() }
        setResult(code, data)
        finish()
    }

    private fun bindUseCases() {
        val provider = cameraProvider ?: return
        val selector = if (useFrontCamera && provider.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA)) {
            CameraSelector.DEFAULT_FRONT_CAMERA
        } else {
            useFrontCamera = false
            CameraSelector.DEFAULT_BACK_CAMERA
        }
        if (!provider.hasCamera(selector)) { finishResult(RESULT_FALLBACK_SYSTEM); return }
        val preview = Preview.Builder().build().also { it.surfaceProvider = ui.previewView.surfaceProvider }
        val capture = ImageCapture.Builder()
            .setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
            .setFlashMode(flashMode)
            .build()
        imageCapture = capture
        try {
            provider.unbindAll()
            provider.bindToLifecycle(this, selector, preview, capture)
        } catch (_: Exception) {
            finishResult(RESULT_FALLBACK_SYSTEM)
        }
    }

    private fun cycleFlash() {
        flashMode = when (flashMode) {
            ImageCapture.FLASH_MODE_AUTO -> ImageCapture.FLASH_MODE_ON
            ImageCapture.FLASH_MODE_ON -> ImageCapture.FLASH_MODE_OFF
            else -> ImageCapture.FLASH_MODE_AUTO
        }
        ui.flashBtn.text = when (flashMode) {
            ImageCapture.FLASH_MODE_ON -> "Flash: On"
            ImageCapture.FLASH_MODE_OFF -> "Flash: Off"
            else -> "Flash: Auto"
        }
        imageCapture?.flashMode = flashMode
    }

    private fun capturePhoto() {
        val capture = imageCapture
        if (isCapturing || capture == null) return
        isCapturing = true
        ui.shutterBtn.isEnabled = false
        val rawOut = File(cacheDir, "cam_raw_${System.currentTimeMillis()}.jpg")
        val watchdog = Runnable { if (isCapturing) fallbackToPreviewFrame(rawOut) }
        timeoutRunnable = watchdog
        mainHandler.postDelayed(watchdog, 3500L)

        val options = ImageCapture.OutputFileOptions.Builder(rawOut).build()
        capture.takePicture(options, ContextCompat.getMainExecutor(this), object : ImageCapture.OnImageSavedCallback {
            override fun onImageSaved(output: ImageCapture.OutputFileResults) {
                mainHandler.removeCallbacks(watchdog)
                if (!isCapturing) { rawOut.delete(); return }
                worker.execute {
                    val processed = CameraImageProcessor.transcodeFile(applicationContext, rawOut)
                    rawOut.delete()
                    runOnUiThread {
                        if (!isCapturing) return@runOnUiThread
                        if (processed != null) toggleConfirmUi(processed) else fallbackToPreviewFrame(rawOut)
                    }
                }
            }

            override fun onError(exception: ImageCaptureException) {
                mainHandler.removeCallbacks(watchdog)
                if (isCapturing) fallbackToPreviewFrame(rawOut)
            }
        })
    }

    private fun fallbackToPreviewFrame(rawOut: File) {
        rawOut.delete()
        val bmp = ui.previewView.bitmap
        if (bmp == null) { isCapturing = false; ui.shutterBtn.isEnabled = true; return }
        worker.execute {
            val saved = CameraImageProcessor.saveBitmap(applicationContext, bmp)
            runOnUiThread {
                if (!isCapturing) return@runOnUiThread
                if (saved != null) toggleConfirmUi(saved) else { isCapturing = false; ui.shutterBtn.isEnabled = true }
            }
        }
    }

    private fun toggleConfirmUi(path: String?) {
        isCapturing = false
        if (path == null) {
            capturedPath?.let { File(it).delete() }
            capturedPath = null
            ui.capturedImageView.setImageDrawable(null)
        } else {
            capturedPath = path
            ui.capturedImageView.setImageBitmap(BitmapFactory.decodeFile(path))
        }
        val confirm = path != null
        ui.capturedImageView.visibility = if (confirm) View.VISIBLE else View.GONE
        ui.confirmBar.visibility = if (confirm) View.VISIBLE else View.GONE
        ui.captureBar.visibility = if (confirm) View.GONE else View.VISIBLE
        ui.flashBtn.visibility = if (confirm) View.GONE else View.VISIBLE
        ui.switchBtn.visibility = if (confirm) View.GONE else View.VISIBLE
        ui.shutterBtn.isEnabled = !confirm
    }

    override fun onDestroy() {
        timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        cameraProvider?.unbindAll()
        worker.shutdown()
        super.onDestroy()
    }
}
