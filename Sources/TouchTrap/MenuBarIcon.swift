import AppKit

/// The little menu bar icon: a hand with a smiley face, tinted by state.
enum MenuBarIcon {
    /// `color == nil` gives a template image (adapts to light/dark menu bars).
    static func image(color: NSColor?, waves: Bool) -> NSImage {
        let width: CGFloat = waves ? 24 : 18
        let image = NSImage(size: NSSize(width: width, height: 18), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let fill = (color ?? .black).cgColor

            // Hand: palm, four fingers and a thumb.
            let hand = CGMutablePath()
            hand.addPath(CGPath(roundedRect: CGRect(x: 4.6, y: 1.2, width: 9.6, height: 8.6), cornerWidth: 3.4, cornerHeight: 3.4, transform: nil))
            for (x, top) in [(4.8, 14.2), (7.3, 16.6), (9.8, 16.2), (12.3, 14.0)] as [(CGFloat, CGFloat)] {
                hand.addPath(CGPath(roundedRect: CGRect(x: x, y: 6.5, width: 2.2, height: top - 6.5), cornerWidth: 1.1, cornerHeight: 1.1, transform: nil))
            }
            var thumb = CGAffineTransform(translationX: 5.4, y: 5.0).rotated(by: 0.75)
            hand.addPath(CGPath(roundedRect: CGRect(x: -1.1, y: 0, width: 2.3, height: 6.2), cornerWidth: 1.15, cornerHeight: 1.15, transform: &thumb))
            ctx.addPath(hand)
            ctx.setFillColor(fill)
            ctx.fillPath()

            // Smiley face cut out of the palm.
            ctx.setBlendMode(.clear)
            for x: CGFloat in [7.6, 11.2] {
                ctx.addPath(CGPath(ellipseIn: CGRect(x: x - 0.8, y: 5.6, width: 1.6, height: 1.8), transform: nil))
                ctx.fillPath()
            }
            let smile = CGMutablePath()
            smile.move(to: CGPoint(x: 7.0, y: 4.2))
            smile.addQuadCurve(to: CGPoint(x: 11.8, y: 4.2), control: CGPoint(x: 9.4, y: 1.8))
            ctx.addPath(smile)
            ctx.setLineWidth(1.2)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.setBlendMode(.normal)

            // Sound waves when it has caught someone.
            if waves {
                for (r, a) in [(CGFloat(3.2), CGFloat(1)), (5.6, 0.7)] {
                    let arc = CGMutablePath()
                    arc.addArc(center: CGPoint(x: 15.6, y: 9), radius: r, startAngle: -0.75, endAngle: 0.75, clockwise: false)
                    ctx.addPath(arc)
                    ctx.setStrokeColor((color ?? .black).withAlphaComponent(a).cgColor)
                    ctx.setLineWidth(1.4)
                    ctx.strokePath()
                }
            }
            return true
        }
        image.isTemplate = color == nil
        return image
    }
}
