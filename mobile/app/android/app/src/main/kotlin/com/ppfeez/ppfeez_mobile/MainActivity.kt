package com.ppfeez.ppfeez_mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Ledger files through the Storage Access Framework (SPEC §2, §6.8): the owner picks
 * or creates the .xlsx, the app keeps a persistable read+write grant on it, and reads
 * and rewrites it in place. No storage permission. Dart side: lib/ledger/documents.dart.
 */
class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ppfeez/saf").setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> startPicker(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(XLSX, "application/octet-stream"))
                }, result)
                "create" -> startPicker(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = XLSX
                    putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                }, result)
                "read" -> background(result) {
                    contentResolver.openInputStream(uri(call))!!.use { it.readBytes() }
                }
                // "wt": truncate, so a shorter file leaves no stale tail.
                "write" -> background(result) {
                    contentResolver.openOutputStream(uri(call), "wt")!!.use { it.write(call.argument<ByteArray>("bytes")!!) }
                    null
                }
                "name" -> background(result) {
                    contentResolver.query(uri(call), arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                        if (c.moveToFirst()) c.getString(0) else null
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun uri(call: MethodCall): Uri = Uri.parse(call.argument<String>("uri")!!)

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("io", e.toString(), null) }
            }
        }
    }

    private fun startPicker(intent: Intent, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "a file picker is already open", null)
            return
        }
        pending = result
        intent.addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
        )
        startActivityForResult(intent, PICK)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK) return
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            contentResolver.takePersistableUriPermission(
                uri, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
            result.success(uri.toString())
        } catch (e: SecurityException) {
            result.error("permission", e.toString(), null)
        }
    }

    companion object {
        private const val PICK = 4711
        private const val XLSX = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    }
}
