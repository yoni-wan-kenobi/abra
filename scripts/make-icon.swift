import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
let output = root.appendingPathComponent("Resources/AppIcon.icns")
let fm = FileManager.default
try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

func render(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(pixels)
    let body = NSRect(x: s * 0.08, y: s * 0.08, width: s * 0.84, height: s * 0.84)
    NSColor(calibratedRed: 0.11, green: 0.11, blue: 0.12, alpha: 1).setFill()
    NSBezierPath(roundedRect: body, xRadius: s * 0.19, yRadius: s * 0.19).fill()

    let inset = s * 0.2
    let gap = s * 0.04
    let colWidth = (body.width - 2 * inset - 2 * gap) / 3
    let colHeight = body.height - 2 * inset
    for i in 0..<3 {
        let x = body.minX + inset + CGFloat(i) * (colWidth + gap)
        let rect = NSRect(x: x, y: body.minY + inset, width: colWidth, height: colHeight)
        if i == 0 {
            NSColor(calibratedRed: 0x0a / 255, green: 0x84 / 255, blue: 1, alpha: 1).setFill()
        } else {
            NSColor(calibratedWhite: 1, alpha: 0.14).setFill()
        }
        NSBezierPath(roundedRect: rect, xRadius: s * 0.04, yRadius: s * 0.04).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try render(pixels: base * scale).write(to: iconset.appendingPathComponent(name))
    }
}

let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try task.run()
task.waitUntilExit()
exit(task.terminationStatus)
