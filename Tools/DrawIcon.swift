import AppKit

// Draw the small sizes at their native resolution to keep the folds sharp.
func render(_ pixels: Int) -> Data {
    let canvas = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: canvas)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    defer { NSGraphicsContext.restoreGraphicsState() }
    let scale = CGFloat(pixels) / 100
    context.cgContext.scaleBy(x: scale, y: scale)
    func color(_ rgb: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
    let background = NSBezierPath(roundedRect: NSRect(x: 8, y: 8, width: 84, height: 84),
                                  xRadius: 20, yRadius: 20)
    NSGradient(starting: color(0x20cdb1), ending: color(0x064563))!.draw(in: background, angle: -70)
    let path = NSBezierPath()
    path.move(to: NSPoint(x: 26, y: 61))
    path.line(to: NSPoint(x: 26, y: 31))
    path.line(to: NSPoint(x: 42, y: 39))
    path.line(to: NSPoint(x: 42, y: 69))
    path.close()
    path.lineJoinStyle = .round
    path.lineWidth = 4
    for rgb in [0x75e6dd, 0x1ba49f, 0xf4fffd] {
        color(rgb).set()
        path.fill()
        path.stroke()
        let mirror = AffineTransform(m11: 1, m12: 0, m21: 0, m22: -1, tX: 16, tY: 100)
        path.transform(using: mirror)
    }
    context.flushGraphics()
    return canvas.representation(using: .png, properties: [:])!
}

let destination = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let name = "icon_\(size)x\(size)\(scale == 1 ? "" : "@2x").png"
        try render(size * scale).write(to: destination.appendingPathComponent(name))
    }
}
