package vn.edu.vhu.ltdd.chuotcon.client

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "chuotcon/maps")
            .setMethodCallHandler { call, result ->
                if (call.method != "moGoogleMaps") {
                    result.notImplemented()
                } else {
                    val query = call.argument<String>("query")?.trim()
                    if (query.isNullOrEmpty()) {
                        result.error("ADDRESS", "Thiếu địa chỉ", null)
                    } else {
                        try {
                            val uri = Uri.parse("geo:0,0?q=" + Uri.encode(query))
                            startActivity(Intent(Intent.ACTION_VIEW, uri)
                                .setPackage("com.google.android.apps.maps"))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                }
            }
    }
}
