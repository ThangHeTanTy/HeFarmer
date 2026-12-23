package vn.hefarmer.app

import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    // Kenh hefarmer/update: noi luu APK tai ve va mo trinh cai dat cua Android
    // (giong HeDeck). Tu viet thay vi dung plugin, vi plugin hay vo moi lan
    // Flutter nang cap. Dart goi o lib/services/updater.dart.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Kenh hefarmer/goi: mo ban phim goi voi so dien san (thu y, khuyen
        // nong). ACTION_DIAL khong can quyen goi dien, bac tu bam nut goi.
        // Dart goi o lib/services/cham_soc_store.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hefarmer/goi")
            .setMethodCallHandler { call, result ->
                if (call.method == "quay") try {
                    val so = Uri.fromParts("tel", call.argument<String>("so")!!, null)
                    startActivity(Intent(Intent.ACTION_DIAL, so))
                    result.success(null)
                } catch (e: Exception) {
                    result.error("goi", e.message, null)
                } else result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hefarmer/update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "apkDir" -> {
                        // Khop voi res/xml/update_paths.xml
                        val dir = File(cacheDir, "updates")
                        dir.mkdirs()
                        // Xoa APK cu, chi giu ban sap tai
                        dir.listFiles()?.forEach { it.delete() }
                        result.success(dir.absolutePath)
                    }
                    "install" -> try {
                        val file = File(call.argument<String>("path")!!)
                        val uri = FileProvider.getUriForFile(
                            this, "$packageName.updates", file)
                        val intent = Intent(Intent.ACTION_VIEW)
                            .setDataAndType(uri, "application/vnd.android.package-archive")
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
