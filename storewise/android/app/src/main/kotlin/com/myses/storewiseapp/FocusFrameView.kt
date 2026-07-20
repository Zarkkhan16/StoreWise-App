package com.myses.storewiseapp

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.util.AttributeSet
import android.view.View

class FocusFrameView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {

    private val paint = Paint().apply {
        color = Color.WHITE
        style = Paint.Style.STROKE
        strokeWidth = 4f
    }

    private val frameRect = Rect()
    private val cornerLength = 50f

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        
        // Calculate frame dimensions (75% of screen width)
        val frameWidth = (w * 0.75).toInt()
        val frameHeight = (frameWidth * 0.18).toInt() // Aspect ratio for date text
        
        // Center the frame
        frameRect.left = (w - frameWidth) / 2
        frameRect.top = (h - frameHeight) / 2
        frameRect.right = frameRect.left + frameWidth
        frameRect.bottom = frameRect.top + frameHeight
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)

        // Draw semi-transparent overlay
        canvas.drawColor(Color.parseColor("#80000000"))

        // Clear the frame area
        canvas.clipOutRect(frameRect)
        canvas.drawColor(Color.TRANSPARENT)
        canvas.restore()

        // Draw corners
        // Top-left corner
        canvas.drawLine(
            frameRect.left.toFloat(),
            frameRect.top.toFloat(),
            frameRect.left + cornerLength,
            frameRect.top.toFloat(),
            paint
        )
        canvas.drawLine(
            frameRect.left.toFloat(),
            frameRect.top.toFloat(),
            frameRect.left.toFloat(),
            frameRect.top + cornerLength,
            paint
        )

        // Top-right corner
        canvas.drawLine(
            frameRect.right.toFloat(),
            frameRect.top.toFloat(),
            frameRect.right - cornerLength,
            frameRect.top.toFloat(),
            paint
        )
        canvas.drawLine(
            frameRect.right.toFloat(),
            frameRect.top.toFloat(),
            frameRect.right.toFloat(),
            frameRect.top + cornerLength,
            paint
        )

        // Bottom-left corner
        canvas.drawLine(
            frameRect.left.toFloat(),
            frameRect.bottom.toFloat(),
            frameRect.left + cornerLength,
            frameRect.bottom.toFloat(),
            paint
        )
        canvas.drawLine(
            frameRect.left.toFloat(),
            frameRect.bottom.toFloat(),
            frameRect.left.toFloat(),
            frameRect.bottom - cornerLength,
            paint
        )

        // Bottom-right corner
        canvas.drawLine(
            frameRect.right.toFloat(),
            frameRect.bottom.toFloat(),
            frameRect.right - cornerLength,
            frameRect.bottom.toFloat(),
            paint
        )
        canvas.drawLine(
            frameRect.right.toFloat(),
            frameRect.bottom.toFloat(),
            frameRect.right.toFloat(),
            frameRect.bottom - cornerLength,
            paint
        )
    }

    fun getFrameRect(): Rect = frameRect
} 