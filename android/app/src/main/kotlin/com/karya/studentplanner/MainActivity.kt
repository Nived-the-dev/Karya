package com.karya.studentplanner

import android.app.Activity
import android.content.Intent
import java.io.ByteArrayOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var exportText: String? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "karya/backup").setMethodCallHandler { call, result ->
            if (pending != null) { result.error("busy", "Finish the open file picker first.", null); return@setMethodCallHandler }
            when (call.method) {
                "export" -> {
                    val content = call.argument<String>("content")
                    if (content == null || content.toByteArray(Charsets.UTF_8).size > 10 * 1024 * 1024) {
                        result.error("size", "Backup must be 10 MB or smaller.", null)
                    } else {
                        pending = result; exportText = content
                        try { startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE); type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, "karya-backup.json")
                        }, 8101) } catch (e: Exception) { finishError() }
                    }
                }
                "import" -> {
                    pending = result
                    try { startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE); type = "*/*"
                    }, 8102) } catch (e: Exception) { finishError() }
                }
                else -> result.notImplemented()
            }
        }
    }
    private fun finishError() {
        pending?.error("file", "Could not read or write the selected backup file.", null)
        pending = null; exportText = null
    }
    @Deprecated("Uses Android document picker activity results")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 8101 && requestCode != 8102) return
        val result = pending ?: return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(if (requestCode == 8101) false else null)
            pending = null; exportText = null; return
        }
        try {
            if (requestCode == 8101) {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(exportText!!.toByteArray(Charsets.UTF_8)) }
                result.success(true)
            } else {
                val buffer = ByteArrayOutputStream()
                contentResolver.openInputStream(uri)!!.use { stream ->
                    val chunk = ByteArray(8192)
                    while (true) {
                        val count = stream.read(chunk)
                        if (count < 0) break
                        if (buffer.size() + count > 10 * 1024 * 1024) throw IllegalArgumentException("File too large")
                        buffer.write(chunk, 0, count)
                    }
                }
                result.success(buffer.toString("UTF-8"))
            }
            pending = null; exportText = null
        } catch (e: Exception) { finishError() }
    }
}
