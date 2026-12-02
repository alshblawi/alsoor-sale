package com.example.foursale_pro

import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "forsale/listing_images",
        ).setMethodCallHandler { call, result ->
            if (call.method != "previewJpeg") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val bytes = call.argument<ByteArray>("bytes")
            val maxEdge = call.argument<Int>("maxEdge") ?: 1600
            if (bytes == null || bytes.isEmpty()) {
                result.error("invalid_image", "Missing photo bytes.", null)
                return@setMethodCallHandler
            }
            try {
                result.success(previewJpeg(bytes, maxEdge.coerceIn(1, 1600)))
            } catch (error: Exception) {
                result.error("invalid_image", "Could not decode image data.", error.message)
            }
        }
    }

    private fun previewJpeg(bytes: ByteArray, maxEdge: Int): ByteArray {
        if (Build.VERSION.SDK_INT < 28) {
            throw IllegalStateException("HEIC preview requires Android 9 or newer.")
        }
        val source = ImageDecoder.createSource(ByteBuffer.wrap(bytes))
        val bitmap = ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            val width = info.size.width
            val height = info.size.height
            val longest = maxOf(width, height)
            if (longest > maxEdge && longest > 0) {
                val scale = maxEdge.toFloat() / longest.toFloat()
                decoder.setTargetSize(
                    (width * scale).toInt().coerceAtLeast(1),
                    (height * scale).toInt().coerceAtLeast(1),
                )
            }
        }
        return try {
            val output = ByteArrayOutputStream()
            if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 82, output)) {
                throw IllegalStateException("Could not encode the preview.")
            }
            output.toByteArray()
        } finally {
            bitmap.recycle()
        }
    }
}
