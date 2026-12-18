package com.smartcrack.smart_crack_detection

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import java.io.File
import java.io.FileOutputStream
import java.nio.FloatBuffer
import kotlin.math.ceil
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

internal class OnDeviceCrackAnalyzer(context: Context) {
    private val appContext = context.applicationContext
    private val environment by lazy { OrtEnvironment.getEnvironment() }
    private var session: OrtSession? = null

    private data class Candidate(
        val index: Int,
        val confidence: Float,
        val centerX: Float,
        val centerY: Float,
        val width: Float,
        val height: Float,
    )

    private data class MaskMetrics(
        val areaPixels: Int,
        val orientation: String,
    )

    private data class PreprocessedImage(
        val tensor: FloatArray,
        val ratio: Double,
        val padLeft: Int,
        val padTop: Int,
        val resizedWidth: Int,
        val resizedHeight: Int,
    )

    fun checkModel() {
        getSession()
    }

    fun analyze(imagePath: String): Map<String, Any> {
        val sourceFile = File(imagePath)
        require(sourceFile.isFile) { "تعذر العثور على الصورة المحددة." }

        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(sourceFile.absolutePath, bounds)
        require(bounds.outWidth > 0 && bounds.outHeight > 0) { "تعذر قراءة الصورة." }

        var sampleSize = 1
        while (max(bounds.outWidth, bounds.outHeight) / sampleSize > MAX_IMAGE_DIMENSION) {
            sampleSize *= 2
        }
        val bitmap = BitmapFactory.decodeFile(
            sourceFile.absolutePath,
            BitmapFactory.Options().apply { inSampleSize = sampleSize },
        ) ?: error("تعذر فك ترميز الصورة.")

        try {
            val preprocessed = preprocess(bitmap)
            val modelSession = getSession()
            val input = OnnxTensor.createTensor(
                environment,
                FloatBuffer.wrap(preprocessed.tensor),
                longArrayOf(1, 3, INPUT_SIZE.toLong(), INPUT_SIZE.toLong()),
            )

            val modelOutputs = try {
                modelSession.run(mapOf(modelSession.inputNames.first() to input))
            } finally {
                input.close()
            }

            try {
                val predictions = readTensor(modelOutputs[0] as OnnxTensor)
                val prototypes = readTensor(modelOutputs[1] as OnnxTensor)
                require(predictions.size >= PREDICTION_CHANNELS * PREDICTION_COUNT) {
                    "شكل مخرجات النموذج لا يطابق النموذج المضمن."
                }
                require(prototypes.size >= MASK_CHANNELS * MASK_SIZE * MASK_SIZE) {
                    "أقنعة النموذج لا تطابق الشكل المتوقع."
                }

                val candidates = findCandidates(predictions)
                val kept = suppressOverlaps(candidates)
                val scaleX = bounds.outWidth.toDouble() / bitmap.width
                val scaleY = bounds.outHeight.toDouble() / bitmap.height
                val detections = kept.mapNotNull { candidate ->
                    val box = toOriginalBox(candidate, preprocessed, bitmap, scaleX, scaleY)
                    val metrics = calculateMaskMetrics(
                        candidate,
                        predictions,
                        prototypes,
                        preprocessed,
                        bitmap.width,
                        bitmap.height,
                        scaleX,
                        scaleY,
                        box,
                    )
                    if (metrics.areaPixels < MIN_MASK_AREA) {
                        null
                    } else {
                        mapOf(
                            "class_name" to "crack",
                            "confidence" to candidate.confidence.toDouble(),
                            "bounding_box" to mapOf(
                                "x" to box[0],
                                "y" to box[1],
                                "width" to max(1, box[2] - box[0]),
                                "height" to max(1, box[3] - box[1]),
                            ),
                            "mask_area_pixels" to metrics.areaPixels,
                            "orientation_hint" to metrics.orientation,
                        )
                    }
                }

                val crackDetected = detections.isNotEmpty()
                return mapOf(
                    "success" to true,
                    "crack_detected" to crackDetected,
                    "crack_count" to detections.size,
                    "message_ar" to if (crackDetected) {
                        "تم اكتشاف ${detections.size} شرخ/شروخ محتملة في الصورة."
                    } else {
                        "لم يتم اكتشاف أي شروخ في الصورة."
                    },
                    "safety_notice_ar" to if (crackDetected) {
                        SAFETY_NOTICE
                    } else {
                        NO_CRACK_NOTICE
                    },
                    "image_width" to bounds.outWidth,
                    "image_height" to bounds.outHeight,
                    "detections" to detections,
                )
            } finally {
                modelOutputs.close()
            }
        } finally {
            bitmap.recycle()
        }
    }

    @Synchronized
    fun close() {
        session?.close()
        session = null
    }

    @Synchronized
    private fun getSession(): OrtSession {
        session?.let { return it }

        val modelFile = File(appContext.filesDir, MODEL_FILE_NAME)
        if (!modelFile.isFile || modelFile.length() == 0L) {
            appContext.assets.open(MODEL_FILE_NAME).use { input ->
                FileOutputStream(modelFile).use { output -> input.copyTo(output) }
            }
        }

        val options = OrtSession.SessionOptions()
        return try {
            options.setIntraOpNumThreads(2)
            environment.createSession(modelFile.absolutePath, options).also {
                session = it
            }
        } finally {
            options.close()
        }
    }

    private fun preprocess(bitmap: Bitmap): PreprocessedImage {
        val ratio = min(
            INPUT_SIZE.toDouble() / bitmap.width,
            INPUT_SIZE.toDouble() / bitmap.height,
        )
        val resizedWidth = (bitmap.width * ratio).roundToInt().coerceIn(1, INPUT_SIZE)
        val resizedHeight = (bitmap.height * ratio).roundToInt().coerceIn(1, INPUT_SIZE)
        val halfPadX = (INPUT_SIZE - resizedWidth) / 2.0
        val halfPadY = (INPUT_SIZE - resizedHeight) / 2.0
        val padLeft = (halfPadX - 0.1).roundToInt()
        val padTop = (halfPadY - 0.1).roundToInt()

        val resized = Bitmap.createScaledBitmap(bitmap, resizedWidth, resizedHeight, true)
        val letterboxed = Bitmap.createBitmap(INPUT_SIZE, INPUT_SIZE, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(letterboxed)
        canvas.drawColor(Color.rgb(114, 114, 114))
        canvas.drawBitmap(
            resized,
            padLeft.toFloat(),
            padTop.toFloat(),
            Paint(Paint.FILTER_BITMAP_FLAG),
        )
        if (resized !== bitmap) resized.recycle()

        val pixels = IntArray(INPUT_SIZE * INPUT_SIZE)
        letterboxed.getPixels(pixels, 0, INPUT_SIZE, 0, 0, INPUT_SIZE, INPUT_SIZE)
        letterboxed.recycle()

        val planeSize = INPUT_SIZE * INPUT_SIZE
        val tensor = FloatArray(3 * planeSize)
        for (index in pixels.indices) {
            val pixel = pixels[index]
            tensor[index] = Color.red(pixel) / 255f
            tensor[planeSize + index] = Color.green(pixel) / 255f
            tensor[2 * planeSize + index] = Color.blue(pixel) / 255f
        }
        return PreprocessedImage(
            tensor = tensor,
            ratio = ratio,
            padLeft = padLeft,
            padTop = padTop,
            resizedWidth = resizedWidth,
            resizedHeight = resizedHeight,
        )
    }

    private fun readTensor(tensor: OnnxTensor): FloatArray {
        val buffer = tensor.floatBuffer
        return FloatArray(buffer.remaining()).also(buffer::get)
    }

    private fun findCandidates(predictions: FloatArray): List<Candidate> {
        val candidates = ArrayList<Candidate>()
        for (index in 0 until PREDICTION_COUNT) {
            val confidence = predictions[4 * PREDICTION_COUNT + index]
            if (confidence < CONFIDENCE_THRESHOLD) continue
            candidates.add(
                Candidate(
                    index = index,
                    confidence = confidence,
                    centerX = predictions[index],
                    centerY = predictions[PREDICTION_COUNT + index],
                    width = predictions[2 * PREDICTION_COUNT + index],
                    height = predictions[3 * PREDICTION_COUNT + index],
                ),
            )
        }
        return candidates.sortedByDescending { it.confidence }
    }

    private fun suppressOverlaps(candidates: List<Candidate>): List<Candidate> {
        val kept = ArrayList<Candidate>()
        for (candidate in candidates) {
            if (kept.none { intersectionOverUnion(candidate, it) > IOU_THRESHOLD }) {
                kept.add(candidate)
            }
        }
        return kept
    }

    private fun intersectionOverUnion(first: Candidate, second: Candidate): Float {
        val firstLeft = first.centerX - first.width / 2f
        val firstTop = first.centerY - first.height / 2f
        val firstRight = first.centerX + first.width / 2f
        val firstBottom = first.centerY + first.height / 2f
        val secondLeft = second.centerX - second.width / 2f
        val secondTop = second.centerY - second.height / 2f
        val secondRight = second.centerX + second.width / 2f
        val secondBottom = second.centerY + second.height / 2f
        val overlapWidth = max(0f, min(firstRight, secondRight) - max(firstLeft, secondLeft))
        val overlapHeight = max(0f, min(firstBottom, secondBottom) - max(firstTop, secondTop))
        val intersection = overlapWidth * overlapHeight
        val union = first.width * first.height + second.width * second.height - intersection
        return if (union > 0f) intersection / union else 0f
    }

    private fun toOriginalBox(
        candidate: Candidate,
        image: PreprocessedImage,
        bitmap: Bitmap,
        scaleX: Double,
        scaleY: Double,
    ): IntArray {
        val left = candidate.centerX - candidate.width / 2f
        val top = candidate.centerY - candidate.height / 2f
        val right = candidate.centerX + candidate.width / 2f
        val bottom = candidate.centerY + candidate.height / 2f
        return intArrayOf(
            ((((left - image.padLeft).toDouble() / image.ratio).roundToInt()) * scaleX).roundToInt()
                .coerceIn(0, (bitmap.width * scaleX).roundToInt()),
            ((((top - image.padTop).toDouble() / image.ratio).roundToInt()) * scaleY).roundToInt()
                .coerceIn(0, (bitmap.height * scaleY).roundToInt()),
            ((((right - image.padLeft).toDouble() / image.ratio).roundToInt()) * scaleX).roundToInt()
                .coerceIn(0, (bitmap.width * scaleX).roundToInt()),
            ((((bottom - image.padTop).toDouble() / image.ratio).roundToInt()) * scaleY).roundToInt()
                .coerceIn(0, (bitmap.height * scaleY).roundToInt()),
        )
    }

    private fun calculateMaskMetrics(
        candidate: Candidate,
        predictions: FloatArray,
        prototypes: FloatArray,
        image: PreprocessedImage,
        bitmapWidth: Int,
        bitmapHeight: Int,
        scaleX: Double,
        scaleY: Double,
        originalBox: IntArray,
    ): MaskMetrics {
        val prototypeSize = MASK_SIZE * MASK_SIZE
        val mask = FloatArray(prototypeSize)
        for (pixel in 0 until prototypeSize) {
            var value = 0f
            for (channel in 0 until MASK_CHANNELS) {
                val coefficient =
                    predictions[(5 + channel) * PREDICTION_COUNT + candidate.index]
                value += coefficient * prototypes[channel * prototypeSize + pixel]
            }
            mask[pixel] =
                (1.0 / (1.0 + exp((-value.toDouble()).coerceIn(-60.0, 60.0)))).toFloat()
        }

        val boxLeft = (candidate.centerX - candidate.width / 2f - image.padLeft)
            .coerceAtLeast(0f)
        val boxTop = (candidate.centerY - candidate.height / 2f - image.padTop)
            .coerceAtLeast(0f)
        val boxRight = (candidate.centerX + candidate.width / 2f - image.padLeft)
            .coerceAtMost(image.resizedWidth.toFloat())
        val boxBottom = (candidate.centerY + candidate.height / 2f - image.padTop)
            .coerceAtMost(image.resizedHeight.toFloat())
        val startX = floor(boxLeft).toInt().coerceIn(0, image.resizedWidth)
        val startY = floor(boxTop).toInt().coerceIn(0, image.resizedHeight)
        val endX = ceil(boxRight).toInt().coerceIn(startX, image.resizedWidth)
        val endY = ceil(boxBottom).toInt().coerceIn(startY, image.resizedHeight)

        var count = 0
        var sumX = 0.0
        var sumY = 0.0
        var sumXX = 0.0
        var sumYY = 0.0
        var sumXY = 0.0
        for (y in startY until endY) {
            val protoY = ((image.padTop + y + 0.5) / INPUT_SIZE * MASK_SIZE - 0.5)
            for (x in startX until endX) {
                val protoX = ((image.padLeft + x + 0.5) / INPUT_SIZE * MASK_SIZE - 0.5)
                if (sample(mask, protoX, protoY) < MASK_THRESHOLD) continue

                val originalX = (((x + 0.5) * bitmapWidth / image.resizedWidth - 0.5) * scaleX)
                    .coerceIn(0.0, (bitmapWidth * scaleX - 1).coerceAtLeast(0.0))
                val originalY = (((y + 0.5) * bitmapHeight / image.resizedHeight - 0.5) * scaleY)
                    .coerceIn(0.0, (bitmapHeight * scaleY - 1).coerceAtLeast(0.0))
                if (originalX < originalBox[0] || originalX >= originalBox[2] ||
                    originalY < originalBox[1] || originalY >= originalBox[3]
                ) {
                    continue
                }
                count++
                sumX += originalX
                sumY += originalY
                sumXX += originalX * originalX
                sumYY += originalY * originalY
                sumXY += originalX * originalY
            }
        }

        val areaScale = (bitmapWidth.toDouble() / image.resizedWidth) *
            (bitmapHeight.toDouble() / image.resizedHeight) * scaleX * scaleY
        val area = (count * areaScale).roundToInt()
        return MaskMetrics(area, estimateOrientation(count, sumX, sumY, sumXX, sumYY, sumXY))
    }

    private fun sample(mask: FloatArray, x: Double, y: Double): Float {
        val clampedX = x.coerceIn(0.0, (MASK_SIZE - 1).toDouble())
        val clampedY = y.coerceIn(0.0, (MASK_SIZE - 1).toDouble())
        val x0 = floor(clampedX).toInt()
        val y0 = floor(clampedY).toInt()
        val x1 = min(x0 + 1, MASK_SIZE - 1)
        val y1 = min(y0 + 1, MASK_SIZE - 1)
        val fx = (clampedX - x0).toFloat()
        val fy = (clampedY - y0).toFloat()
        val top = mask[y0 * MASK_SIZE + x0] * (1f - fx) +
            mask[y0 * MASK_SIZE + x1] * fx
        val bottom = mask[y1 * MASK_SIZE + x0] * (1f - fx) +
            mask[y1 * MASK_SIZE + x1] * fx
        return top * (1f - fy) + bottom * fy
    }

    private fun estimateOrientation(
        count: Int,
        sumX: Double,
        sumY: Double,
        sumXX: Double,
        sumYY: Double,
        sumXY: Double,
    ): String {
        if (count < 10) return "غير محدد (مساحة صغيرة)"
        val meanX = sumX / count
        val meanY = sumY / count
        val covarianceX = sumXX / count - meanX * meanX
        val covarianceY = sumYY / count - meanY * meanY
        val covarianceXY = sumXY / count - meanX * meanY
        val discriminant = sqrt(
            ((covarianceX - covarianceY) * (covarianceX - covarianceY) +
                4.0 * covarianceXY * covarianceXY).coerceAtLeast(0.0),
        )
        val major = max((covarianceX + covarianceY + discriminant) / 2.0, 1e-6)
        val minor = max((covarianceX + covarianceY - discriminant) / 2.0, 0.0)
        if (minor / major > 0.45) return "متشعب أو شبكي الاتجاه"

        var angle = Math.toDegrees(0.5 * kotlin.math.atan2(
            2.0 * covarianceXY,
            covarianceX - covarianceY,
        ))
        angle = kotlin.math.abs(angle)
        if (angle > 90.0) angle = 180.0 - angle
        return when {
            angle <= 22.5 -> "أفقي تقريبًا"
            angle >= 67.5 -> "رأسي تقريبًا"
            else -> "مائل"
        }
    }

    private companion object {
        const val MODEL_FILE_NAME = "crack_seg.onnx"
        const val INPUT_SIZE = 640
        const val PREDICTION_CHANNELS = 37
        const val PREDICTION_COUNT = 8400
        const val MASK_CHANNELS = 32
        const val MASK_SIZE = 160
        const val MAX_IMAGE_DIMENSION = 2048
        const val CONFIDENCE_THRESHOLD = 0.25f
        const val IOU_THRESHOLD = 0.45f
        const val MASK_THRESHOLD = 0.5f
        const val MIN_MASK_AREA = 10
        const val SAFETY_NOTICE =
            "إخلاء مسؤولية هندسية: هذا التقرير أداة مساعدة استرشادية تعتمد على التحليل البصري بالذكاء الاصطناعي، ولا يُغني عن الفحص الميداني من مهندس إنشائي مرخص."
        const val NO_CRACK_NOTICE =
            "تنبيه مهم: عدم اكتشاف شرخ في هذه الصورة لا يضمن السلامة الإنشائية؛ فقد توجد عيوب داخلية أو شروخ دقيقة خارج نطاق الكاميرا."
    }
}
