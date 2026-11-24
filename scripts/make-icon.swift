import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let spriteFile = root.appendingPathComponent("Resources/abra.svg")
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
let output = root.appendingPathComponent("Resources/AppIcon.icns")
let menuBarWork = root.appendingPathComponent("build/menubar")
let menuBarOutput = root.appendingPathComponent("Resources/MenuBarIcon.tiff")
let fm = FileManager.default
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

/// The sprite as a bitmap with one pixel per sprite pixel. Reads the plain `<rect>` SVG the logo maker exports.
func loadSprite() -> CGImage {
    guard let svg = try? String(contentsOf: spriteFile, encoding: .utf8) else { fail("can't read \(spriteFile.path)") }
    func matches(_ pattern: String) -> [[Int]] {
        let regex = try! NSRegularExpression(pattern: pattern)
        return regex.matches(in: svg, range: NSRange(svg.startIndex..., in: svg)).map { match in
            (1..<match.numberOfRanges).map { Int(svg[Range(match.range(at: $0), in: svg)!], radix: $0 == 5 ? 16 : 10)! }
        }
    }
    guard let viewBox = matches(#"viewBox="0 0 (\d+) (\d+)""#).first else { fail("no viewBox in \(spriteFile.path)") }
    let rects = matches(##"<rect x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)" fill="#([0-9A-Fa-f]{6})"/>"##)
    guard !rects.isEmpty else { fail("no pixels in \(spriteFile.path)") }

    let (width, height) = (viewBox[0], viewBox[1])
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    for r in rects {
        context.setFillColor(color(UInt32(r[4])))
        // SVG rows run top down; Core Graphics runs bottom up.
        context.fill(CGRect(x: r[0], y: height - r[1] - r[3], width: r[2], height: r[3]))
    }
    return context.makeImage()!
}

let sprite = loadSprite()

func render(pixels: Int) -> Data {
    let s = CGFloat(pixels)
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    let body = CGRect(x: s * 0.08, y: s * 0.08, width: s * 0.84, height: s * 0.84)
    let tile = CGPath(roundedRect: body, cornerWidth: s * 0.19, cornerHeight: s * 0.19, transform: nil)
    context.saveGState()
    context.addPath(tile)
    context.clip()
    let gradient = CGGradient(colorsSpace: sRGB, colors: [color(0x483D31), color(0x5C4F40)] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: body.minY), end: CGPoint(x: 0, y: body.maxY), options: [])
    // Stroked along the clipped edge, so only the inner half shows.
    context.addPath(tile)
    context.setStrokeColor(color(0xF2C14E, alpha: 0.4))
    context.setLineWidth(max(1, body.width / 64))
    context.strokePath()
    context.restoreGState()

    // Whole screen pixels per sprite pixel keeps the sprite crisp. Below that (the 16 px icon) it is smoothed instead.
    let target = s * 0.5
    let scale = (target / CGFloat(sprite.width)).rounded(.down)
    let size = scale >= 1 ? scale * CGFloat(sprite.width) : target
    let origin = CGPoint(x: (body.midX - size / 2).rounded(), y: (body.midY - size / 2).rounded())
    context.interpolationQuality = scale >= 1 ? .none : .high
    context.draw(sprite, in: CGRect(origin: origin, size: CGSize(width: size, height: size * CGFloat(sprite.height) / CGFloat(sprite.width))))

    let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

/// The sprite alone, one point per sprite pixel, at `scale` screen pixels per point. No smoothing.
func renderMenuBar(scale: Int) -> Data {
    let context = CGContext(
        data: nil, width: sprite.width * scale, height: sprite.height * scale, bitsPerComponent: 8, bytesPerRow: 0,
        space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.interpolationQuality = .none
    context.draw(sprite, in: CGRect(x: 0, y: 0, width: context.width, height: context.height))
    let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
    rep.size = NSSize(width: sprite.width, height: sprite.height)
    return rep.representation(using: .png, properties: [:])!
}

func run(_ tool: String, _ arguments: [String]) throws {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: tool)
    task.arguments = arguments
    try task.run()
    task.waitUntilExit()
    if task.terminationStatus != 0 { exit(task.terminationStatus) }
}

for dir in [iconset, menuBarWork] {
    try? fm.removeItem(at: dir)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
}

for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try render(pixels: base * scale).write(to: iconset.appendingPathComponent(name))
    }
}
try run("/usr/bin/iconutil", ["-c", "icns", iconset.path, "-o", output.path])

let menuBarOneX = menuBarWork.appendingPathComponent("MenuBarIcon.png")
let menuBarTwoX = menuBarWork.appendingPathComponent("MenuBarIcon@2x.png")
try renderMenuBar(scale: 1).write(to: menuBarOneX)
try renderMenuBar(scale: 2).write(to: menuBarTwoX)
try run("/usr/bin/tiffutil", ["-cathidpicheck", menuBarOneX.path, menuBarTwoX.path, "-out", menuBarOutput.path])
