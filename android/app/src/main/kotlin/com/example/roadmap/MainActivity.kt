package com.example.roadmap

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.cutebuddie.app/oauth"
    private var oauthChannel: MethodChannel? = null
    private var pendingCallbackUrl: String? = null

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
                    else -> result.notImplemented()
                }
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
