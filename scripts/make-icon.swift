// Draws the app icon and writes Resources/AppIcon.icns. Run: swift scripts/make-icon.swift
import AppKit
import CoreText

func draw(size: CGFloat) -> NSBitmapImageRep {
    let px = Int(size)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = size / 1024 // design on a 1024 grid

    // Body: Apple's icon grid puts an 824-point rounded square inside the 1024 canvas.
    let body = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let bodyPath = NSBezierPath(roundedRect: body, xRadius: 185 * s, yRadius: 185 * s)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowOffset = NSSize(width: 0, height: -10 * s)
    shadow.shadowBlurRadius = 24 * s
    shadow.set()
    NSColor(red: 0.78, green: 0.10, blue: 0.13, alpha: 1).setFill()
    bodyPath.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: NSColor(red: 0.93, green: 0.26, blue: 0.24, alpha: 1),
               ending: NSColor(red: 0.70, green: 0.07, blue: 0.11, alpha: 1))!.draw(in: bodyPath, angle: -90)

    // Key: a darker base under a lighter face gives the keycap its depth.
    let key = NSRect(x: 232 * s, y: 250 * s, width: 560 * s, height: 540 * s)
    NSColor(white: 0.80, alpha: 1).setFill()
    NSBezierPath(roundedRect: key.offsetBy(dx: 0, dy: -34 * s), xRadius: 96 * s, yRadius: 96 * s).fill()
    let face = NSBezierPath(roundedRect: key, xRadius: 96 * s, yRadius: 96 * s)
    NSGradient(starting: .white, ending: NSColor(white: 0.93, alpha: 1))!.draw(in: face, angle: -90)

    // Letter.
    var font = NSFont.systemFont(ofSize: 360 * s, weight: .heavy)
    if let rounded = font.fontDescriptor.withDesign(.rounded) { font = NSFont(descriptor: rounded, size: 360 * s)! }
    let text = NSAttributedString(string: "Đ", attributes: [
        .font: font, .foregroundColor: NSColor(red: 0.76, green: 0.09, blue: 0.13, alpha: 1),
    ])
    // Center the glyph's outline, not its line box.
    let line = CTLineCreateWithAttributedString(text)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.textPosition = CGPoint(x: key.midX - bounds.width / 2 - bounds.minX, y: key.midY - bounds.height / 2 - bounds.minY)
    CTLineDraw(line, ctx)

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        try draw(size: CGFloat(points * scale)).representation(using: .png, properties: [:])!
            .write(to: iconset.appendingPathComponent(name))
    }
}
let out = root.appendingPathComponent("Resources/AppIcon.icns")
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", out.path]
try iconutil.run()
iconutil.waitUntilExit()
try draw(size: 1024).representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/dev/null"))
print(iconutil.terminationStatus == 0 ? "Wrote \(out.path)" : "iconutil failed")
