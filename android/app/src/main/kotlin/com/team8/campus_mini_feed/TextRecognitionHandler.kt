package com.team8.campus_mini_feed

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/**
 * On-device OCR. The Korean model (which also reads Latin letters) is bundled
 * in the APK, so recognition needs neither a download nor a network.
 */
class TextRecognitionHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    private val worker = Executors.newSingleThreadExecutor()
    private val mainThread = Handler(Looper.getMainLooper())

    // Runs the completion callback where ML Kit finishes, so a busy UI thread
    // does not inflate the measured time.
    private val direct = Executor { it.run() }
    private var recognizer: TextRecognizer? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "recognize") {
            result.notImplemented()
            return
        }
        val path = call.argument<String>("path")
        if (path.isNullOrEmpty()) {
            result.error("BAD_IMAGE", "No image path", null)
            return
        }
        val client = recognizer
            ?: TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build())
                .also { recognizer = it }
        // Decoding a photo is slow; keep it off the UI thread and out of the timing.
        worker.execute {
            val image = try {
                InputImage.fromFilePath(context, Uri.fromFile(File(path)))
            } catch (error: Exception) {
                fail(result, "BAD_IMAGE", error)
                return@execute
            }
            try {
                val started = SystemClock.elapsedRealtimeNanos()
                client.process(image)
                    .addOnSuccessListener(direct) { text ->
                        val elapsedMs = (SystemClock.elapsedRealtimeNanos() - started) / 1_000_000.0
                        val reply = mapOf(
                            "text" to text.text,
                            "lines" to text.textBlocks.sumOf { it.lines.size },
                            "inferenceMs" to elapsedMs,
                            "width" to image.width,
                            "height" to image.height,
                        )
                        mainThread.post { result.success(reply) }
                    }
                    .addOnFailureListener(direct) { error -> fail(result, "OCR_FAILED", error) }
            } catch (error: Exception) {
                fail(result, "OCR_FAILED", error)
            }
        }
    }

    fun close() {
        worker.shutdown()
        recognizer?.close()
        recognizer = null
    }

    private fun fail(result: MethodChannel.Result, code: String, error: Exception) {
        mainThread.post { result.error(code, error.message, null) }
    }
}
