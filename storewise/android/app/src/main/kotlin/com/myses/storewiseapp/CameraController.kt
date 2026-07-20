package com.myses.storewiseapp

import android.content.Context
import android.graphics.*
import android.hardware.camera2.*
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.util.Size
import android.view.Surface
import android.view.SurfaceView
import android.view.SurfaceHolder
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class CameraController(
    private val context: Context,
    private val channel: MethodChannel
) {
    private var cameraDevice: CameraDevice? = null
    private var captureSession: CameraCaptureSession? = null
    private var imageReader: ImageReader? = null
    private var backgroundThread: HandlerThread? = null
    private var backgroundHandler: Handler? = null
    private var surfaceView: SurfaceView? = null
    private var overlayView: CameraOverlayView? = null
    private var overlayText: String = "Place expiration date here"

    // Store camera characteristics
    private var sensorOrientation: Int = 0
    private var captureSize: Size? = null

    fun getPreviewView(): SurfaceView {
        if (surfaceView == null) {
            println("CameraController: Creating new SurfaceView")
            surfaceView = SurfaceView(context)
        }
        return surfaceView!!
    }

    fun getOverlayView(): CameraOverlayView {
        if (overlayView == null) {
            overlayView = CameraOverlayView(context)
        }
        overlayView?.setOverlayText(this.overlayText)
        return overlayView!!
    }

    fun initialize(result: MethodChannel.Result) {
        try {
            println("CameraController: initialize called")
            startBackgroundThread()
            val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager

            // Find the back-facing camera explicitly
            val cameraId = findBackCamera(cameraManager) ?: run {
                result.error("CAMERA_ERROR", "No back camera found", null)
                return
            }

            println("CameraController: Using camera ID: $cameraId")

            // Get camera characteristics
            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            sensorOrientation = characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0
            println("CameraController: Sensor orientation: $sensorOrientation")

            // Get the optimal capture size
            val map = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
            captureSize = map?.getOutputSizes(ImageFormat.JPEG)
                ?.filter { it.width <= 4000 && it.height <= 4000 } // Avoid huge resolutions
                ?.maxByOrNull { it.width * it.height } // Get largest reasonable size
                ?: Size(1920, 1080) // Fallback

            println("CameraController: Using capture size: ${captureSize?.width}x${captureSize?.height}")

            // Create ImageReader with actual camera resolution
            imageReader = ImageReader.newInstance(
                captureSize!!.width,
                captureSize!!.height,
                ImageFormat.JPEG,
                2
            )

            cameraManager.openCamera(cameraId, object : CameraDevice.StateCallback() {
                override fun onOpened(camera: CameraDevice) {
                    cameraDevice = camera
                    result.success(null)
                }
                override fun onDisconnected(camera: CameraDevice) {
                    camera.close()
                    cameraDevice = null
                }
                override fun onError(camera: CameraDevice, error: Int) {
                    camera.close()
                    cameraDevice = null
                    result.error("CAMERA_ERROR", "Failed to open camera: error $error", null)
                }
            }, backgroundHandler)
        } catch (e: Exception) {
            result.error("CAMERA_ERROR", "Failed to initialize camera", e.message)
        }
    }

    private fun findBackCamera(cameraManager: CameraManager): String? {
        for (cameraId in cameraManager.cameraIdList) {
            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            val facing = characteristics.get(CameraCharacteristics.LENS_FACING)
            if (facing == CameraCharacteristics.LENS_FACING_BACK) {
                return cameraId
            }
        }
        return null
    }

    fun startPreview(result: MethodChannel.Result, overlayText: String?) {
        try {
            println("CameraController: startPreview called")
            overlayText?.let {
                this.overlayText = it
                println("CameraController: Set overlay text to: $it")
            }
            val surfaceView = getPreviewView()
            val holder = surfaceView.holder

            if (holder.surface != null && holder.surface.isValid) {
                startCameraPreviewWithSurface(holder.surface, result)
            } else {
                holder.addCallback(object : SurfaceHolder.Callback {
                    override fun surfaceCreated(holder: SurfaceHolder) {
                        println("CameraController: Surface created, starting preview")
                        startCameraPreviewWithSurface(holder.surface, result)
                        holder.removeCallback(this)
                    }
                    override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {}
                    override fun surfaceDestroyed(holder: SurfaceHolder) {}
                })
            }
        } catch (e: Exception) {
            result.error("CAMERA_ERROR", "Failed to start preview", e.message)
        }
    }

    private fun startCameraPreviewWithSurface(surface: Surface, result: MethodChannel.Result) {
        try {
            val previewRequestBuilder = cameraDevice?.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
            previewRequestBuilder?.addTarget(surface)

            val surfaces = mutableListOf<Surface>()
            surfaces.add(surface)
            imageReader?.let { surfaces.add(it.surface) }

            cameraDevice?.createCaptureSession(
                surfaces,
                object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(session: CameraCaptureSession) {
                        captureSession = session
                        try {
                            session.setRepeatingRequest(
                                previewRequestBuilder?.build()!!,
                                null,
                                backgroundHandler
                            )
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("CAMERA_ERROR", "Failed to start preview", e.message)
                        }
                    }
                    override fun onConfigureFailed(session: CameraCaptureSession) {
                        result.error("CAMERA_ERROR", "Failed to configure camera session", null)
                    }
                },
                backgroundHandler
            )
        } catch (e: Exception) {
            result.error("CAMERA_ERROR", "Failed to start preview", e.message)
        }
    }

    fun takePicture(result: MethodChannel.Result) {
        try {
            println("CameraController: takePicture called")
            val imageReader = imageReader ?: run {
                result.error("CAMERA_ERROR", "ImageReader is null", null)
                return
            }
            val captureSession = captureSession ?: run {
                result.error("CAMERA_ERROR", "CaptureSession is null", null)
                return
            }

            val captureRequestBuilder = cameraDevice?.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
            captureRequestBuilder?.addTarget(imageReader.surface)

            val file = File(context.cacheDir, "IMG_${System.currentTimeMillis()}.jpg")

            imageReader.setOnImageAvailableListener({ reader ->
                println("CameraController: Image available from ImageReader")
                val image = reader.acquireLatestImage()
                try {
                    val buffer = image.planes[0].buffer
                    val bytes = ByteArray(buffer.remaining())
                    buffer.get(bytes)

                    val originalBitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                    println("CameraController: Original image: ${originalBitmap.width}x${originalBitmap.height}")

                    // Get overlay rectangle
                    val overlayView = getOverlayView()
                    val relativeRect = overlayView.getCaptureRectRelative()

                    // Transform coordinates based on sensor orientation
                    val (transformedRect, needsRotation) = transformCoordinates(
                        relativeRect,
                        sensorOrientation,
                        originalBitmap.width,
                        originalBitmap.height
                    )

                    println("CameraController: Transformed crop: left=${transformedRect.left}, top=${transformedRect.top}, right=${transformedRect.right}, bottom=${transformedRect.bottom}")

                    // Crop the image
                    val croppedBitmap = cropBitmap(originalBitmap, transformedRect)

                    // Save the cropped image
                    FileOutputStream(file).use { outputStream ->
                        croppedBitmap.compress(Bitmap.CompressFormat.JPEG, 90, outputStream)
                    }

                    println("CameraController: Cropped image saved: ${file.absolutePath}")

                    originalBitmap.recycle()
                    croppedBitmap.recycle()

                    result.success(file.absolutePath)
                } catch (e: Exception) {
                    println("CameraController: Error processing image: ${e.message}")
                    e.printStackTrace()
                    result.error("CAMERA_ERROR", "Failed to process image", e.message)
                } finally {
                    image.close()
                }
            }, backgroundHandler)

            captureSession.capture(
                captureRequestBuilder?.build()!!,
                null,
                backgroundHandler
            )
        } catch (e: Exception) {
            result.error("CAMERA_ERROR", "Failed to take picture", e.message)
        }
    }

    private fun transformCoordinates(
        relativeRect: RectF,
        sensorOrientation: Int,
        imageWidth: Int,
        imageHeight: Int
    ): Pair<Rect, Boolean> {
        // Transform overlay coordinates based on sensor orientation
        val (left, top, right, bottom) = when (sensorOrientation) {
            90 -> {
                // Portrait device, landscape sensor (most common)
                val l = relativeRect.top
                val t = 1.0f - relativeRect.right
                val r = relativeRect.bottom
                val b = 1.0f - relativeRect.left
                listOf(l, t, r, b)
            }
            270 -> {
                // Inverted orientation
                val l = 1.0f - relativeRect.bottom
                val t = relativeRect.left
                val r = 1.0f - relativeRect.top
                val b = relativeRect.right
                listOf(l, t, r, b)
            }
            180 -> {
                // Upside down
                val l = 1.0f - relativeRect.right
                val t = 1.0f - relativeRect.bottom
                val r = 1.0f - relativeRect.left
                val b = 1.0f - relativeRect.top
                listOf(l, t, r, b)
            }
            else -> {
                // 0 degrees - no rotation needed
                listOf(relativeRect.left, relativeRect.top, relativeRect.right, relativeRect.bottom)
            }
        }

        // Convert to pixel coordinates
        val cropLeft = (left * imageWidth).toInt().coerceIn(0, imageWidth - 1)
        val cropTop = (top * imageHeight).toInt().coerceIn(0, imageHeight - 1)
        val cropRight = (right * imageWidth).toInt().coerceIn(cropLeft + 1, imageWidth)
        val cropBottom = (bottom * imageHeight).toInt().coerceIn(cropTop + 1, imageHeight)

        return Pair(Rect(cropLeft, cropTop, cropRight, cropBottom), sensorOrientation != 0)
    }

    private fun cropBitmap(bitmap: Bitmap, cropRect: Rect): Bitmap {
        val width = cropRect.width().coerceAtLeast(1)
        val height = cropRect.height().coerceAtLeast(1)

        return Bitmap.createBitmap(
            bitmap,
            cropRect.left,
            cropRect.top,
            width,
            height
        )
    }

    fun dispose(result: MethodChannel.Result) {
        try {
            dispose()
            result.success(null)
        } catch (e: Exception) {
            result.error("CAMERA_ERROR", "Failed to dispose camera", e.message)
        }
    }

    fun dispose() {
        println("CameraController: dispose called")
        try {
            captureSession?.close()
            captureSession = null
            cameraDevice?.close()
            cameraDevice = null
            imageReader?.close()
            imageReader = null
            surfaceView = null
            overlayView = null
            stopBackgroundThread()
        } catch (e: Exception) {
            println("CameraController: Error in dispose: ${e.message}")
            e.printStackTrace()
        }
    }

    private fun startBackgroundThread() {
        backgroundThread = HandlerThread("CameraBackground").apply {
            start()
            backgroundHandler = Handler(looper)
        }
    }

    private fun stopBackgroundThread() {
        backgroundThread?.quitSafely()
        try {
            backgroundThread?.join()
            backgroundThread = null
            backgroundHandler = null
        } catch (e: InterruptedException) {
            e.printStackTrace()
        }
    }
}