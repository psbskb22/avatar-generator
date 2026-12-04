package com.psbskb.avatargenerator

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

class MainActivity : FlutterActivity() {
    /** A save waiting for the answer to the storage permission dialog (Android 9 and older). */
    private var pendingSave: PendingSave? = null

    private class PendingSave(
        val bytes: ByteArray,
        val name: String,
        val result: MethodChannel.Result,
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // See lib/app/avatar/avatar_saver_native.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GALLERY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveImage" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val name = call.argument<String>("name")
                        if (bytes == null || name == null) {
                            result.error("BAD_ARGS", "saveImage needs bytes and a name.", null)
                        } else {
                            saveImage(bytes, name, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Adds a PNG to the gallery, in Pictures/Avatar Generator, and answers with that album. */
    private fun saveImage(bytes: ByteArray, name: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            result.answer { saveWithMediaStore(bytes, name) }
            return
        }
        if (checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            result.answer { saveToPictures(bytes, name) }
            return
        }
        if (pendingSave != null) {
            result.error("BUSY", "A storage permission request is already open.", null)
            return
        }
        pendingSave = PendingSave(bytes, name, result)
        requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), STORAGE_REQUEST)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != STORAGE_REQUEST) return
        val save = pendingSave ?: return
        pendingSave = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            save.result.answer { saveToPictures(save.bytes, save.name) }
        } else {
            save.result.error(
                "PERMISSION_DENIED",
                "Allow storage access in the app settings to save avatars.",
                null,
            )
        }
    }

    /** Android 10 and later: no permission needed. MediaStore renames duplicates itself. */
    @RequiresApi(Build.VERSION_CODES.Q)
    private fun saveWithMediaStore(bytes: ByteArray, name: String): String {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/$ALBUM")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
            ?: throw IOException("Could not add the image to the gallery.")
        try {
            contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                ?: throw IOException("Could not write the image.")
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
        } catch (error: Exception) {
            contentResolver.delete(uri, null, null)
            throw error
        }
        return "Pictures/$ALBUM"
    }

    /** Android 9 and older, with the storage permission granted. */
    @Suppress("DEPRECATION")
    private fun saveToPictures(bytes: ByteArray, name: String): String {
        val folder = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
            ALBUM,
        )
        if (!folder.isDirectory && !folder.mkdirs()) {
            throw IOException("Could not create $folder.")
        }
        val stem = name.substringBeforeLast('.')
        val extension = name.substringAfterLast('.', "png")
        var file = File(folder, name)
        var n = 2
        while (file.exists()) {
            file = File(folder, "$stem ($n).$extension")
            n++
        }
        file.writeBytes(bytes)
        MediaScannerConnection.scanFile(this, arrayOf(file.path), arrayOf("image/png"), null)
        return "Pictures/$ALBUM"
    }

    private fun MethodChannel.Result.answer(save: () -> String) {
        try {
            success(save())
        } catch (error: Exception) {
            error("SAVE_FAILED", error.message ?: "Could not save the image.", null)
        }
    }

    companion object {
        private const val GALLERY_CHANNEL = "com.psbskb.avatargenerator/gallery"
        private const val STORAGE_REQUEST = 1
        private const val ALBUM = "Avatar Generator"
    }
}
