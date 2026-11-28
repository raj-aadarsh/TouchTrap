import AppKit

/// TouchTrap's icon: a raised "stop" hand with alarm waves, drawn in code.
enum TrapIcon {
    static func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: a)
    }

    static func cgImage(size: Int) -> CGImage {
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
        draw(ctx)
        return ctx.makeImage()!
    }

    static func image(size: CGFloat) -> NSImage {
        NSImage(cgImage: cgImage(size: Int(size * 2)), size: NSSize(width: size, height: size))
    }

    static func draw(_ ctx: CGContext) {
        let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.32))
        ctx.addPath(tile)
        ctx.setFillColor(rgb(0xE5302F))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(tile)
        ctx.clip()
        let bg = CGGradient(colorsSpace: nil, colors: [rgb(0xFF8A3D), rgb(0xF0383A), rgb(0xA3123A)] as CFArray, locations: [0, 0.55, 1])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: 150, y: 924), end: CGPoint(x: 874, y: 100), options: [])
        let gloss = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF, 0.2), rgb(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gloss, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 560), options: [])

        // Alarm waves on both sides
        let c = CGPoint(x: 512, y: 500)
        for (i, r) in [CGFloat(300), 360].enumerated() {
            for side: CGFloat in [-1, 1] {
                let start: CGFloat = side > 0 ? -0.55 : .pi - 0.55
                let arc = CGMutablePath()
                arc.addArc(center: c, radius: r, startAngle: start, endAngle: start + 1.1, clockwise: false)
                ctx.addPath(arc)
                ctx.setStrokeColor(rgb(0xFFFFFF, i == 0 ? 0.75 : 0.45))
                ctx.setLineWidth(i == 0 ? 30 : 24)
                ctx.setLineCap(.round)
                ctx.strokePath()
            }
        }
        ctx.restoreGState()

        // Raised hand: palm + four fingers + thumb, as one rounded silhouette.
        let hand = CGMutablePath()
        hand.addPath(CGPath(roundedRect: CGRect(x: 392, y: 300, width: 250, height: 250), cornerWidth: 90, cornerHeight: 90, transform: nil))
        let fingers: [(CGFloat, CGFloat, CGFloat)] = [(398, 500, 200), (458, 500, 250), (518, 500, 240), (578, 500, 196)]
        for (x, y, h) in fingers {
            hand.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: 58, height: h), cornerWidth: 29, cornerHeight: 29, transform: nil))
        }
        var thumbT = CGAffineTransform(translationX: 430, y: 390).rotated(by: 0.6)
        hand.addPath(CGPath(roundedRect: CGRect(x: -31, y: -20, width: 62, height: 200), cornerWidth: 31, cornerHeight: 31, transform: &thumbT))
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: rgb(0x5A0A1A, 0.5))
        ctx.addPath(hand)
        ctx.setFillColor(rgb(0xFFF6F0))
        ctx.fillPath()
        ctx.restoreGState()
        // Soft shading on the hand
        ctx.saveGState()
        ctx.addPath(hand)
        ctx.clip()
        let hg = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF), rgb(0xFFE2D6)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(hg, start: CGPoint(x: 0, y: 760), end: CGPoint(x: 0, y: 300), options: [])
        ctx.restoreGState()
        drawFunFace(ctx)
    }

    /// A cheeky little face on the palm: a wink, a big grin and a tongue out.
    private static func drawFunFace(_ ctx: CGContext) {
        let ink = rgb(0x3A1220)
        func stroke(_ path: CGPath, _ width: CGFloat, _ color: CGColor = rgb(0x3A1220)) {
            ctx.addPath(path)
            ctx.setStrokeColor(color)
            ctx.setLineWidth(width)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokePath()
        }
        // Rosy cheeks
        for x: CGFloat in [448, 586] {
            ctx.addPath(CGPath(ellipseIn: CGRect(x: x - 24, y: 380, width: 48, height: 26), transform: nil))
            ctx.setFillColor(rgb(0xFF7A8A, 0.5))
            ctx.fillPath()
        }
        // Winking left eye  ^
        let wink = CGMutablePath()
        wink.move(to: CGPoint(x: 462, y: 432))
        wink.addQuadCurve(to: CGPoint(x: 502, y: 432), control: CGPoint(x: 482, y: 462))
        stroke(wink, 14)
        // Open right eye with a sparkle
        ctx.addPath(CGPath(ellipseIn: CGRect(x: 535, y: 420, width: 34, height: 40), transform: nil))
        ctx.setFillColor(ink)
        ctx.fillPath()
        ctx.addPath(CGPath(ellipseIn: CGRect(x: 543, y: 442, width: 11, height: 11), transform: nil))
        ctx.setFillColor(rgb(0xFFFFFF))
        ctx.fillPath()
        // Playful raised eyebrow over the open eye
        let brow = CGMutablePath()
        brow.move(to: CGPoint(x: 532, y: 478))
        brow.addQuadCurve(to: CGPoint(x: 574, y: 484), control: CGPoint(x: 552, y: 496))
        stroke(brow, 11)
        // Big open grin with the tongue sticking out
        let grin = CGMutablePath()
        grin.move(to: CGPoint(x: 466, y: 384))
        grin.addQuadCurve(to: CGPoint(x: 570, y: 384), control: CGPoint(x: 518, y: 300))
        grin.addQuadCurve(to: CGPoint(x: 466, y: 384), control: CGPoint(x: 518, y: 378))
        grin.closeSubpath()
        ctx.addPath(grin)
        ctx.setFillColor(ink)
        ctx.fillPath()
        ctx.saveGState()
        ctx.addPath(grin)
        ctx.clip()
        ctx.addPath(CGPath(ellipseIn: CGRect(x: 500, y: 318, width: 44, height: 40), transform: nil))
        ctx.setFillColor(rgb(0xFF5C70))
        ctx.fillPath()
        ctx.restoreGState()
        // Tongue poking out below the lip
        let tongue = CGMutablePath()
        tongue.move(to: CGPoint(x: 502, y: 344))
        tongue.addQuadCurve(to: CGPoint(x: 540, y: 344), control: CGPoint(x: 521, y: 300))
        ctx.addPath(tongue)
        ctx.setFillColor(rgb(0xFF5C70))
        ctx.fillPath()
        let crease = CGMutablePath()
        crease.move(to: CGPoint(x: 521, y: 340))
        crease.addLine(to: CGPoint(x: 521, y: 326))
        stroke(crease, 4, rgb(0xC23048))
    }

    static func writeIconSet(to dir: String) {
        let url = URL(fileURLWithPath: dir)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
            let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
            try? NSBitmapImageRep(cgImage: cgImage(size: points * scale)).representation(using: .png, properties: [:])?
                .write(to: url.appendingPathComponent(name))
        }
        print("wrote \(url.path)")
    }
}
