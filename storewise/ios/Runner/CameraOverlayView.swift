import UIKit

class CameraOverlayView: UIView {
    private var overlayText: String = "Place expiration date here"
    private var captureRect: CGRect = CGRect(x: 0.175, y: 0.44, width: 0.65, height: 0.12)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupOverlay()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupOverlay()
    }

    private func setupOverlay() {
        backgroundColor = UIColor.clear
        isUserInteractionEnabled = false
        isOpaque = false
        print("CameraOverlayView: setupOverlay completed")
    }

    func setOverlayText(_ text: String) {
        print("CameraOverlayView: setOverlayText called with: \(text)")
        overlayText = text
        setNeedsDisplay()
    }

    func getCaptureRectRelative() -> CGRect {
        return captureRect
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        print("CameraOverlayView: layoutSubviews called, bounds: \(bounds)")
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)

        print("CameraOverlayView: draw called with rect: \(rect)")

        guard let context = UIGraphicsGetCurrentContext() else {
            print("CameraOverlayView: ERROR - No graphics context")
            return
        }

        // Ensure we have proper bounds
        if rect.width == 0 || rect.height == 0 {
            print("CameraOverlayView: WARNING - Zero size rect")
            return
        }

        // Clear the context
        context.clear(rect)

        // Calculate capture rectangle (65% width, 12% height - matching Android)
        let captureWidth = rect.width * 0.65
        let captureHeight = rect.height * 0.12
        let captureX = (rect.width - captureWidth) / 2
        let captureY = (rect.height - captureHeight) / 2

        let captureRectScreen = CGRect(
            x: captureX,
            y: captureY,
            width: captureWidth,
            height: captureHeight
        )

        print("CameraOverlayView: Capture rect (screen): \(captureRectScreen)")

        // Update stored capture rect for relative coordinates
        captureRect = CGRect(
            x: captureX / rect.width,
            y: captureY / rect.height,
            width: captureWidth / rect.width,
            height: captureHeight / rect.height
        )

        print("CameraOverlayView: Capture rect (relative): \(captureRect)")

        // Draw semi-transparent overlay over entire view
        context.setFillColor(UIColor.black.withAlphaComponent(0.5).cgColor)
        context.fill(rect)

        // Clear the capture area (make it transparent)
        context.setBlendMode(.clear)
        context.fill(captureRectScreen)
        context.setBlendMode(.normal)

        // Draw white border around capture area
        context.setStrokeColor(UIColor.white.cgColor)
        context.setLineWidth(3.0)
        context.stroke(captureRectScreen)

        // Draw corner markers
        let cornerLength: CGFloat = 50
        let cornerWidth: CGFloat = 3

        context.setLineWidth(cornerWidth)
        context.setStrokeColor(UIColor.white.cgColor)

        // Top-left corner
        context.move(to: CGPoint(x: captureRectScreen.minX, y: captureRectScreen.minY + cornerLength))
        context.addLine(to: CGPoint(x: captureRectScreen.minX, y: captureRectScreen.minY))
        context.addLine(to: CGPoint(x: captureRectScreen.minX + cornerLength, y: captureRectScreen.minY))
        context.strokePath()

        // Top-right corner
        context.move(to: CGPoint(x: captureRectScreen.maxX - cornerLength, y: captureRectScreen.minY))
        context.addLine(to: CGPoint(x: captureRectScreen.maxX, y: captureRectScreen.minY))
        context.addLine(to: CGPoint(x: captureRectScreen.maxX, y: captureRectScreen.minY + cornerLength))
        context.strokePath()

        // Bottom-left corner
        context.move(to: CGPoint(x: captureRectScreen.minX, y: captureRectScreen.maxY - cornerLength))
        context.addLine(to: CGPoint(x: captureRectScreen.minX, y: captureRectScreen.maxY))
        context.addLine(to: CGPoint(x: captureRectScreen.minX + cornerLength, y: captureRectScreen.maxY))
        context.strokePath()

        // Bottom-right corner
        context.move(to: CGPoint(x: captureRectScreen.maxX - cornerLength, y: captureRectScreen.maxY))
        context.addLine(to: CGPoint(x: captureRectScreen.maxX, y: captureRectScreen.maxY))
        context.addLine(to: CGPoint(x: captureRectScreen.maxX, y: captureRectScreen.maxY - cornerLength))
        context.strokePath()

        // Draw instruction text below the rectangle
        let textAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor.white,
            .font: UIFont.systemFont(ofSize: 16, weight: .medium),
            .strokeColor: UIColor.black,
            .strokeWidth: -2.0
        ]

        let textSize = overlayText.size(withAttributes: textAttributes)
        let textRect = CGRect(
            x: (rect.width - textSize.width) / 2,
            y: captureRectScreen.maxY + 20,
            width: textSize.width,
            height: textSize.height
        )

        overlayText.draw(in: textRect, withAttributes: textAttributes)

        print("CameraOverlayView: Drawing completed")
    }
}