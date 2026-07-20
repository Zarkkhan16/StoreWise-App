package com.myses.storewiseapp

import android.content.Context
import android.view.View
import android.widget.FrameLayout
import io.flutter.plugin.platform.PlatformView

class CameraView(
    private val context: Context,
    private val viewId: Int,
    private val cameraController: CameraController?
) : PlatformView {
    private val frameLayout: FrameLayout = FrameLayout(context)

    init {
        println("CameraView: init called (viewId=$viewId)")
        // Add the camera preview and overlay to the frame layout
        cameraController?.let { controller ->
            println("CameraView: Adding preview and overlay views")
            val previewView = controller.getPreviewView()
            val overlayView = controller.getOverlayView()
            
            // Remove from any existing parent before adding to avoid conflicts
            (previewView.parent as? android.view.ViewGroup)?.let { parent ->
                println("CameraView: Removing previewView from existing parent")
                parent.removeView(previewView)
            }
            (overlayView.parent as? android.view.ViewGroup)?.let { parent ->
                println("CameraView: Removing overlayView from existing parent")
                parent.removeView(overlayView)
            }
            
            frameLayout.addView(previewView)
            frameLayout.addView(overlayView)
            println("CameraView: Views added to frameLayout")
        } ?: println("CameraView: cameraController is null!")
    }

    override fun getView(): View {
        return frameLayout
    }

    override fun dispose() {
        // Clean up resources if needed
    }
} 