package com.example.roadmap

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.cutebuddie.app/oauth"
    private val filesChannelName = "com.cutebuddie.app/files"
    private val notificationsChannelName = "com.cutebuddie.app/notifications"
    private val pickImageRequestCode = 4102
    private val notifPermissionRequestCode = 4103
    private var oauthChannel: MethodChannel? = null
    private var pendingCallbackUrl: String? = null
    private var pendingImageResult: MethodChannel.Result? = null
    private var lastSavedPdfUri: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        oauthChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "openOAuthUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrEmpty()) {
                            result.error("INVALID_URL", "Missing OAuth URL", null)
                            return@setMethodCallHandler
                        }
                        openInBrowser(url)
                        result.success(null)
                    }
                    "getInitialCallbackUrl" -> {
                        result.success(pendingCallbackUrl)
                        pendingCallbackUrl = null
                    }
                    "openMailto" -> {
                        val to = call.argument<String>("to") ?: "manbhalodiya22@gmail.com"
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val mailUri = Uri.parse(
                            "mailto:${Uri.encode(to)}?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}"
                        )
                        val mailIntent = Intent(Intent.ACTION_SENDTO, mailUri).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(mailIntent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, filesChannelName).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickProfileImage" -> {
                        if (pendingImageResult != null) {
                            result.error("IN_PROGRESS", "Image picker already active", null)
                            return@setMethodCallHandler
                        }
                        pendingImageResult = result
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "image/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(
                            Intent.createChooser(intent, "Select Profile Picture"),
                            pickImageRequestCode
                        )
                    }
                    "savePdfToDownloads" -> {
                        val fileName = call.argument<String>("fileName")
                        val bytes = call.argument<ByteArray>("bytes")
                        if (fileName.isNullOrEmpty() || bytes == null) {
                            result.error("INVALID_ARGS", "Missing fileName or bytes", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val savedPath = savePdfToDownloads(fileName, bytes)
                            result.success(savedPath)
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message, null)
                        }
                    }
                    "openPdf" -> {
                        val target = call.argument<String>("target")
                        var uri: Uri? = null
                        if (!target.isNullOrEmpty() && !target.startsWith("Downloads/")) {
                            val f = File(target)
                            if (f.exists()) {
                                uri = try {
                                    FileProvider.getUriForFile(
                                        this@MainActivity,
                                        "${packageName}.fileprovider",
                                        f
                                    )
                                } catch (_: Exception) {
                                    null
                                }
                            }
                        } else {
                            uri = lastSavedPdfUri
                        }
                        if (uri != null) {
                            val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/pdf")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            try {
                                val chooser = Intent.createChooser(viewIntent, "Open PDF")
                                chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(chooser)
                                result.success(true)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "openMailto" -> {
                        val to = call.argument<String>("to") ?: "manbhalodiya22@gmail.com"
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val mailUri = Uri.parse(
                            "mailto:${Uri.encode(to)}?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}"
                        )
                        val mailIntent = Intent(Intent.ACTION_SENDTO, mailUri).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(mailIntent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notificationsChannelName).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        DailyReminderReceiver.ensureChannel(this@MainActivity)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this@MainActivity,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                ActivityCompat.requestPermissions(
                                    this@MainActivity,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    notifPermissionRequestCode
                                )
                            }
                            result.success(granted)
                        } else {
                            result.success(true)
                        }
                    }
                    "showNow" -> {
                        val id = call.argument<Int>("id") ?: (System.currentTimeMillis() % 100000).toInt()
                        val title = call.argument<String>("title") ?: "CuteBuddie"
                        val body = call.argument<String>("body") ?: ""
                        DailyReminderReceiver.showSystemNotification(
                            this@MainActivity,
                            id,
                            title,
                            body
                        )
                        result.success(true)
                    }
                    "scheduleDaily" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val hour = call.argument<Int>("hour") ?: 9
                        val minute = call.argument<Int>("minute") ?: 0
                        val title = call.argument<String>("title") ?: "CuteBuddie Study Reminder"
                        val body = call.argument<String>("body")
                            ?: "Your daily learning & practice questions are ready!"
                        if (enabled) {
                            DailyReminderReceiver.scheduleNextDailyAlarm(
                                this@MainActivity,
                                hour,
                                minute,
                                title,
                                body
                            )
                        } else {
                            DailyReminderReceiver.cancelDailyAlarm(this@MainActivity)
                        }
                        result.success(true)
                    }
                    "openMailto" -> {
                        val to = call.argument<String>("to") ?: "manbhalodiya22@gmail.com"
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        val mailUri = Uri.parse(
                            "mailto:${Uri.encode(to)}?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}"
                        )
                        val mailIntent = Intent(Intent.ACTION_SENDTO, mailUri).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(mailIntent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun savePdfToDownloads(fileName: String, bytes: ByteArray): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                    put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                if (uri != null) {
                    resolver.openOutputStream(uri)?.use { stream ->
                        stream.write(bytes)
                        stream.flush()
                    }
                    values.clear()
                    values.put(MediaStore.Downloads.IS_PENDING, 0)
                    resolver.update(uri, values, null, null)
                    lastSavedPdfUri = uri
                    return "Downloads/$fileName"
                }
            } catch (_: Exception) {
                // Fall back to app external Downloads dir with FileProvider
            }
        }
        val fallbackDir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: cacheDir
        if (!fallbackDir.exists()) fallbackDir.mkdirs()
        val outFile = File(fallbackDir, fileName)
        outFile.writeBytes(bytes)
        lastSavedPdfUri = FileProvider.getUriForFile(
            this,
            "${packageName}.fileprovider",
            outFile
        )
        return outFile.absolutePath
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == pickImageRequestCode) {
            val callback = pendingImageResult
            pendingImageResult = null
            if (callback == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }
            try {
                val uri = data.data!!
                val outFile = File(filesDir, "profile_avatar_${System.currentTimeMillis()}.jpg")
                var rotationDegrees = 0f
                try {
                    contentResolver.openInputStream(uri)?.use { exifStream ->
                        val exif = ExifInterface(exifStream)
                        rotationDegrees = when (exif.getAttributeInt(
                            ExifInterface.TAG_ORIENTATION,
                            ExifInterface.ORIENTATION_NORMAL
                        )) {
                            ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                            ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                            ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                            else -> 0f
                        }
                    }
                } catch (_: Exception) {}

                val decoded = contentResolver.openInputStream(uri)?.use { input ->
                    BitmapFactory.decodeStream(input)
                }
                if (decoded != null) {
                    val oriented = if (rotationDegrees != 0f) {
                        val matrix = Matrix().apply { postRotate(rotationDegrees) }
                        Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true).also {
                            if (it != decoded) decoded.recycle()
                        }
                    } else {
                        decoded
                    }
                    val maxDim = 256
                    val scale = minOf(maxDim.toFloat() / oriented.width, maxDim.toFloat() / oriented.height, 1f)
                    val targetW = (oriented.width * scale).toInt().coerceAtLeast(1)
                    val targetH = (oriented.height * scale).toInt().coerceAtLeast(1)
                    val scaled = Bitmap.createScaledBitmap(oriented, targetW, targetH, true)
                    outFile.outputStream().use { output ->
                        scaled.compress(Bitmap.CompressFormat.JPEG, 75, output)
                    }
                    if (scaled != oriented) scaled.recycle()
                    oriented.recycle()
                } else {
                    contentResolver.openInputStream(uri)?.use { input ->
                        outFile.outputStream().use { output ->
                            input.copyTo(output)
                        }
                    }
                }
                callback.success(outFile.absolutePath)
            } catch (e: Exception) {
                callback.error("PICK_FAILED", e.message, null)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureOAuthIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureOAuthIntent(intent)
    }

    private fun captureOAuthIntent(intent: Intent?) {
        val data = intent?.data ?: return
        if (data.scheme == "cutebuddie") {
            val url = data.toString()
            if (oauthChannel != null) {
                oauthChannel?.invokeMethod("onOAuthCallback", url)
            } else {
                pendingCallbackUrl = url
            }
        }
    }

    private fun openInBrowser(url: String) {
        val uri = Uri.parse(url)
        val chromeIntent = Intent(Intent.ACTION_VIEW, uri).apply {
            setPackage("com.android.chrome")
        }
        val canUseChrome = chromeIntent.resolveActivity(packageManager) != null
        val targetIntent = if (canUseChrome) chromeIntent else Intent(Intent.ACTION_VIEW, uri)
        startActivity(targetIntent)
    }
}
