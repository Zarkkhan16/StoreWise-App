package com.myses.storewiseapp

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.util.AttributeSet
import android.view.View

class CameraOverlayView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {

    private val paint = Paint().apply {
        color = Color.WHITE
        style = Paint.Style.STROKE
        strokeWidth = 3f
    }
    
    private val textPaint = Paint().apply {
        color = Color.WHITE
        textSize = 48f
        textAlign = Paint.Align.CENTER
        isAntiAlias = true
    }

    private val overlayRect = Rect()
    private var overlayText: String = "Place expiration date here"
    private val cornerLength = 50f

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)

        // Calculate the rectangle position for expiration date capture
        // Make it smaller and more rectangular for better date recognition
        val width = width
        val height = height
        val rectWidth = (width * 0.65).toInt()  // Reduced to 65% to match crop area better
        val rectHeight = (height * 0.12).toInt() // Reduced to 12% for tighter crop
        val left = (width - rectWidth) / 2
        val top = (height - rectHeight) / 2

        overlayRect.set(left, top, left + rectWidth, top + rectHeight)

        // Draw semi-transparent overlay
        canvas.drawColor(Color.parseColor("#80000000"))

        // Draw the rectangle
        canvas.drawRect(overlayRect, paint)

        // Draw corners
        // Top-left corner
        canvas.drawLine(
            overlayRect.left.toFloat(),
            overlayRect.top.toFloat(),
            overlayRect.left + cornerLength,
            overlayRect.top.toFloat(),
            paint
        )
        canvas.drawLine(
            overlayRect.left.toFloat(),
            overlayRect.top.toFloat(),
            overlayRect.left.toFloat(),
            overlayRect.top + cornerLength,
            paint
        )

        // Top-right corner
        canvas.drawLine(
            overlayRect.right.toFloat(),
            overlayRect.top.toFloat(),
            overlayRect.right - cornerLength,
            overlayRect.top.toFloat(),
            paint
        )
        canvas.drawLine(
            overlayRect.right.toFloat(),
            overlayRect.top.toFloat(),
            overlayRect.right.toFloat(),
            overlayRect.top + cornerLength,
            paint
        )

        // Bottom-left corner
        canvas.drawLine(
            overlayRect.left.toFloat(),
            overlayRect.bottom.toFloat(),
            overlayRect.left + cornerLength,
            overlayRect.bottom.toFloat(),
            paint
        )
        canvas.drawLine(
            overlayRect.left.toFloat(),
            overlayRect.bottom.toFloat(),
            overlayRect.left.toFloat(),
            overlayRect.bottom - cornerLength,
            paint
        )

        // Bottom-right corner
        canvas.drawLine(
            overlayRect.right.toFloat(),
            overlayRect.bottom.toFloat(),
            overlayRect.right - cornerLength,
            overlayRect.bottom.toFloat(),
            paint
        )
        canvas.drawLine(
            overlayRect.right.toFloat(),
            overlayRect.bottom.toFloat(),
            overlayRect.right.toFloat(),
            overlayRect.bottom - cornerLength,
            paint
        )
        
        // Draw instruction text above the rectangle
        val centerX = overlayRect.centerX().toFloat()
        val textY = overlayRect.top - 60f
        canvas.drawText(overlayText, centerX, textY, textPaint)
    }

    fun getCaptureRect(): Rect {
        // Return the current overlay rectangle coordinates
        return Rect(overlayRect)
    }

    fun getCaptureRectRelative(): android.graphics.RectF {
        // Return the overlay rectangle as relative coordinates (0.0 to 1.0)
        val width = width.toFloat()
        val height = height.toFloat()
        return android.graphics.RectF(
            overlayRect.left / width,
            overlayRect.top / height,
            overlayRect.right / width,
            overlayRect.bottom / height
        )
    }
    
    fun setOverlayText(text: String) {
        overlayText = text
        invalidate() // Trigger a redraw
    }
} 