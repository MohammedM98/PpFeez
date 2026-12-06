package com.ppfeez.ppfeez_mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.content.FileProvider
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Two channels:
 * - "ppfeez/saf": ledger files through the Storage Access Framework (SPEC §2, §6.8). The owner
 *   picks or creates the .xlsx, the app keeps a persistable read+write grant on it, and reads
 *   and rewrites it in place. No storage permission. Dart side: lib/ledger/documents.dart.
 * - "ppfeez/installer": opens Android's installer for a verified update APK
 *   (lib/update/github_updates.dart).
 * - "ppfeez/window": FLAG_SECURE (no screenshots, blank in recent apps; SPEC §11).
 * A FlutterFragmentActivity because local_auth (app lock) needs one.
 */
class MainActivity : FlutterFragmentActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "ppfeez/saf").setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> startPicker(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                    // "any": a database backup; otherwise only spreadsheets.
                    if (call.argument<Boolean>("any") != true) {
                        putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(XLSX, "application/octet-stream"))
                    }
                }, result)
                "create" -> startPicker(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = call.argument<String>("mime") ?: XLSX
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
                // Other apps get read access to this one file only, for this intent.
                "share" -> handOff(Intent.createChooser(
                    Intent(Intent.ACTION_SEND).apply {
                        type = XLSX
                        putExtra(Intent.EXTRA_STREAM, uri(call))
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }, null), result)
                "open" -> handOff(Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri(call), XLSX)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                }, result)
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "ppfeez/window").setMethodCallHandler { call, result ->
            if (call.method != "secure") return@setMethodCallHandler result.notImplemented()
            if (call.arguments as Boolean) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            result.success(null)
        }
        MethodChannel(messenger, "ppfeez/installer").setMethodCallHandler { call, result ->
            if (call.method != "install") return@setMethodCallHandler result.notImplemented()
            install(call, result)
        }
    }

    private fun install(call: MethodCall, result: MethodChannel.Result) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:$packageName"),
                    ),
                )
                return result.error("NEEDS_PERMISSION", null, null)
            }
            val apk = File(call.argument<String>("path")!!)
            val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
            startActivity(
                Intent(Intent.ACTION_VIEW)
                    .setDataAndType(uri, "application/vnd.android.package-archive")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            result.success(null)
        } catch (e: Exception) {
            result.error("INSTALL_FAILED", e.message, null)
        }
    }

    private fun handOff(intent: Intent, result: MethodChannel.Result) {
        try {
            startActivity(intent)
            result.success(null)
        } catch (e: android.content.ActivityNotFoundException) {
            result.error("no_app", e.toString(), null)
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
