import AppKit
import CoreGraphics
import WakelaneCore

/// One vector template for every mode. Nominal visible bounds: 24 × 20 pt.
/// The 26 × 22 pt canvas gives a one-point antialiasing margin.
/// Nothing outside the cup changes when the state changes.
enum CupIcon {
    static func image(for icon: MenuBarIcon) -> NSImage {
        let size = NSSize(width: 26, height: 22)
        let image = NSImage(size: size, flipped: true) { rect in
            guard let c = NSGraphicsContext.current?.cgContext else { return false }
            c.saveGState()
            defer { c.restoreGState() }
            c.translateBy(x: rect.minX, y: rect.minY)
            c.scaleBy(x: rect.width / size.width, y: rect.height / size.height)
            c.setStrokeColor(CGColor(gray: 0, alpha: 1))
            c.setFillColor(CGColor(gray: 0, alpha: 1))
            c.setLineWidth(2)
            c.setLineCap(.round)
            c.setLineJoin(.round)

            let cup = CGMutablePath()
            cup.move(to: CGPoint(x: 3, y: 2))
            cup.addLine(to: CGPoint(x: 18, y: 2))
            cup.addLine(to: CGPoint(x: 18, y: 11))
            cup.addQuadCurve(to: CGPoint(x: 10.5, y: 17), control: CGPoint(x: 18, y: 17))
            cup.addQuadCurve(to: CGPoint(x: 3, y: 11), control: CGPoint(x: 3, y: 17))
            cup.closeSubpath()
            c.addPath(cup)
            c.drawPath(using: icon == .display ? .fillStroke : .stroke)

            c.move(to: CGPoint(x: 18, y: 5))
            c.addLine(to: CGPoint(x: 20, y: 5))
            c.addQuadCurve(to: CGPoint(x: 24, y: 9), control: CGPoint(x: 24, y: 5))
            c.addQuadCurve(to: CGPoint(x: 18, y: 13), control: CGPoint(x: 24, y: 13))
            c.move(to: CGPoint(x: 2, y: 20))
            c.addLine(to: CGPoint(x: 20, y: 20))
            c.strokePath()

            if icon == .active {
                // Leave a clear negative-space gap between the outline and liquid.
                let liquid = CGMutablePath()
                liquid.move(to: CGPoint(x: 5.6, y: 9.5))
                liquid.addLine(to: CGPoint(x: 15.4, y: 9.5))
                liquid.addLine(to: CGPoint(x: 15.4, y: 11))
                liquid.addQuadCurve(to: CGPoint(x: 10.5, y: 14.5), control: CGPoint(x: 15.4, y: 14.5))
                liquid.addQuadCurve(to: CGPoint(x: 5.6, y: 11), control: CGPoint(x: 5.6, y: 14.5))
                liquid.closeSubpath()
                c.addPath(liquid)
                c.fillPath()
            } else if icon == .paused {
                c.move(to: CGPoint(x: 8, y: 6.5))
                c.addLine(to: CGPoint(x: 8, y: 12))
                c.move(to: CGPoint(x: 13, y: 6.5))
                c.addLine(to: CGPoint(x: 13, y: 12))
                c.strokePath()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
