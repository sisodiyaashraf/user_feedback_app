package com.example.user_feedback_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.example.user_feedback_app/media_store"
    private val storagePermCode = 9001
    private val executor = Executors.newSingleThreadExecutor()
    private val cameraHelper by lazy { CameraCaptureHelper(this, executor) }

    private var channel: MethodChannel? = null
    private var pendingCall: MethodCall? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel = methodChannel
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "saveToDownloads" -> handleSaveToDownloads(call, result)
                "checkPlayServices" -> handleCheckPlayServices(result)
                "captureCameraImage" -> cameraHelper.startCapture(result)
                "consumeLostCameraCapture" -> executor.execute {
                    val path = cameraHelper.consumeLostCapture()
                    runOnUiThread { result.success(path) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun handleCheckPlayServices(result: MethodChannel.Result) {
        val api = GoogleApiAvailability.getInstance()
        val status = api.isGooglePlayServicesAvailable(this)
        result.success(
            mapOf(
                "available" to (status == ConnectionResult.SUCCESS),
                "statusCode" to status,
                "statusName" to api.getErrorString(status),
                "sdkInt" to Build.VERSION.SDK_INT,
                "signedBuildType" to EnvInfoHelper.getSignedBuildType(this)
            )
        )
    }

    private fun handleSaveToDownloads(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")
        val sourcePath = call.argument<String>("sourcePath")
        val bytes = call.argument<ByteArray>("bytes")
        if (fileName.isNullOrBlank() || (sourcePath.isNullOrBlank() && bytes == null)) {
            result.error("invalid_args", "Missing fileName or file content", null)
            return
        }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                pendingCall = call
                pendingResult = result
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                    storagePermCode
                )
                return
            }
        }
        executeSave(call, result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (cameraHelper.onPermissionResult(requestCode, grantResults)) return
        if (requestCode == storagePermCode) {
            val call = pendingCall
            val result = pendingResult
            pendingCall = null
            pendingResult = null
            if (call != null && result != null) {
                val granted = grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
                if (granted) {
                    executeSave(call, result)
                } else {
                    result.error(
                        "permission_denied",
                        "Storage permission is required on Android 9 and below to save to Downloads.",
                        null
                    )
                }
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (cameraHelper.onActivityResult(requestCode, resultCode, data)) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun executeSave(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")!!
        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
        val sourcePath = call.argument<String>("sourcePath")
        val bytes = call.argument<ByteArray>("bytes")
        val subFolder = call.argument<String>("subFolder") ?: ""

        executor.execute {
            try {
                val saved = MediaStoreWriter.saveToDownloads(
                    applicationContext,
                    fileName,
                    mimeType,
                    sourcePath,
                    bytes,
                    subFolder
                ) { progress ->
                    runOnUiThread {
                        channel?.invokeMethod(
                            "saveProgress",
                            mapOf("fileName" to fileName, "progress" to progress)
                        )
                    }
                }
                runOnUiThread { result.success(saved) }
            } catch (e: InsufficientStorageException) {
                runOnUiThread { result.error("insufficient_storage", e.message, null) }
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
}
