import AppKit

// Draws the .dmg window background at 1x and 2x and combines them into one TIFF, so Finder picks the sharp one on
// Retina screens. Positions match scripts/make-dmg.sh: icons centered at (170, 188) and (470, 188).

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let work = root.appendingPathComponent("build/dmg-background")
let output = root.appendingPathComponent("Resources/dmg-background.tiff")
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

// Taller than the 400pt window content, so the picture still reaches the bottom whatever height Finder gives the
// title bar.
let width: CGFloat = 640
let height: CGFloat = 440

func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func render(scale: CGFloat) -> Data {
    let context = CGContext(
        data: nil, width: Int(width * scale), height: Int(height * scale), bitsPerComponent: 8, bytesPerRow: 0,
        space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.scaleBy(x: scale, y: scale)
    // Lay out top down, like Finder's icon positions.
    context.translateBy(x: 0, y: height)
    context.scaleBy(x: 1, y: -1)

    let gradient = CGGradient(colorsSpace: sRGB, colors: [color(0x2A241D), color(0x1E1A15)] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 400), options: [.drawsAfterEndLocation])

    let tray = CGRect(x: 58, y: 56, width: 524, height: 264)
    let trayPath = CGPath(roundedRect: tray, cornerWidth: 22, cornerHeight: 22, transform: nil)
    context.addPath(trayPath)
    context.setFillColor(color(0x000000, alpha: 0.24))
    context.fillPath()

    // Inner shadow along the top: a ring around the tray casts its shadow inward, clipped to the tray.
    context.saveGState()
    context.addPath(trayPath)
    context.clip()
    let ring = CGMutablePath()
    ring.addRect(tray.insetBy(dx: -10, dy: -10))
    ring.addPath(trayPath)
    context.setShadow(offset: CGSize(width: 0, height: 1), blur: 3, color: color(0x000000, alpha: 0.45))
    context.addPath(ring)
    context.setFillColor(color(0x000000))
    context.fillPath(using: .evenOdd)
    context.restoreGState()

    context.addPath(CGPath(roundedRect: tray.insetBy(dx: -0.5, dy: -0.5), cornerWidth: 22.5, cornerHeight: 22.5, transform: nil))
    context.setStrokeColor(color(0xF2C14E, alpha: 0.30))
    context.setLineWidth(1)
    context.strokePath()

    let gold = color(0xF2C14E)
    context.setStrokeColor(gold)
    context.setLineWidth(2.5)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.saveGState()
    context.setLineDash(phase: 0, lengths: [2, 9])
    context.move(to: CGPoint(x: 269, y: 188))
    context.addLine(to: CGPoint(x: 361, y: 188))
    context.strokePath()
    context.restoreGState()
    context.move(to: CGPoint(x: 357, y: 180))
    context.addLine(to: CGPoint(x: 367, y: 188))
    context.addLine(to: CGPoint(x: 357, y: 196))
    context.strokePath()

    let caption = NSAttributedString(string: "Drag Abra into Applications", attributes: [
        .font: NSFont.systemFont(ofSize: 12.5),
        .foregroundColor: NSColor(cgColor: color(0xF5EFE6, alpha: 0.55))!,
    ])
    let size = caption.size()
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
    caption.draw(at: NSPoint(x: ((width - size.width) / 2).rounded(), y: 350))
    NSGraphicsContext.restoreGraphicsState()

    let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
    rep.size = NSSize(width: width, height: height)
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
try? fm.removeItem(at: work)
try fm.createDirectory(at: work, withIntermediateDirectories: true)
let oneX = work.appendingPathComponent("background.png")
let twoX = work.appendingPathComponent("background@2x.png")
try render(scale: 1).write(to: oneX)
try render(scale: 2).write(to: twoX)

let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/tiffutil")
task.arguments = ["-cathidpicheck", oneX.path, twoX.path, "-out", output.path]
try task.run()
task.waitUntilExit()
exit(task.terminationStatus)
