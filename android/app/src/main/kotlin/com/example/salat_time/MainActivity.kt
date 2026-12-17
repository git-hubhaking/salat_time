package com.example.salat_time

import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "salat_time/sound")
            .setMethodCallHandler { call, result ->
                if (call.method != "pick") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT < 29) {
                    result.error("old", "Needs Android 10 or newer.", null)
                } else if (pending != null) {
                    result.error("busy", "File picker is already open.", null)
                } else {
                    pending = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("audio/*")
                    startActivityForResult(intent, 71)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 71) return
        val result = pending ?: return
        pending = null
        val source = data?.data
        if (resultCode != RESULT_OK || source == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                val file = copyToNotifications(source)
                runOnUiThread { result.success(file) }
            } catch (e: Exception) {
                runOnUiThread { result.error("copy", "Could not add this file.", null) }
            }
        }.start()
    }

    // Copies the file to Notifications/SalatTime so Android can play it
    private fun copyToNotifications(source: Uri): Map<String, String> {
        var name = "My sound"
        contentResolver.query(source, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) name = it.getString(0) }
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, name)
            put(MediaStore.Audio.Media.MIME_TYPE, contentResolver.getType(source) ?: "audio/mpeg")
            put(MediaStore.Audio.Media.RELATIVE_PATH, "Notifications/SalatTime")
            put(MediaStore.Audio.Media.IS_NOTIFICATION, 1)
        }
        val target = contentResolver.insert(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values)!!
        contentResolver.openInputStream(source)!!.use { input ->
            contentResolver.openOutputStream(target)!!.use { input.copyTo(it) }
        }
        return mapOf("uri" to target.toString(), "name" to name)
    }
}