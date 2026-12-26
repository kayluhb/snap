// Draws AppIcon.icns. Run from the repository root: swift scripts/make-icon.swift
// The tile, colors and line weight match the icon of the Tab app.
import AppKit

// All geometry is on Apple's 1024-point icon grid, with the origin at the bottom left.
let canvas: CGFloat = 1024
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tileRadius: CGFloat = 185
let screen = CGRect(x: 286, y: 340, width: 452, height: 344)
let screenRadius: CGFloat = 76
let lineWidth: CGFloat = 56

func color(_ hex: Int) -> CGColor {
    let channel = { (shift: Int) in CGFloat((hex >> shift) & 0xFF) / 255 }
    return CGColor(srgbRed: channel(16), green: channel(8), blue: channel(0), alpha: 1)
}

let tileTop = color(0x292E3D)
let tileBottom = color(0x12151C)
let mint = color(0x73D9A6)

func rounded(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func drawTile(_ context: CGContext) {
    let gradient = CGGradient(colorsSpace: nil, colors: [tileBottom, tileTop] as CFArray, locations: nil)!
    context.saveGState()
    context.addPath(rounded(tile, radius: tileRadius))
    context.clip()
    context.drawLinearGradient(
        gradient, start: CGPoint(x: 0, y: tile.minY), end: CGPoint(x: 0, y: tile.maxY), options: []
    )
    context.restoreGState()
}

/// An outlined screen whose left half is filled by a snapped window.
func drawGlyph(_ context: CGContext) {
    context.saveGState()
    context.addPath(rounded(screen, radius: screenRadius))
    context.clip()
    context.setFillColor(mint)
    context.fill(screen.divided(atDistance: screen.width / 2, from: .minXEdge).slice)
    context.restoreGState()

    let inset = lineWidth / 2
    context.addPath(rounded(screen.insetBy(dx: inset, dy: inset), radius: screenRadius - inset))
    context.setStrokeColor(mint)
    context.setLineWidth(lineWidth)
    context.strokePath()
}

func pngData(pixels: Int) -> Data {
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.scaleBy(x: CGFloat(pixels) / canvas, y: CGFloat(pixels) / canvas)
    drawTile(context)
    drawGlyph(context)
    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

let files = FileManager.default
let workFolder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let iconset = workFolder.appendingPathComponent("AppIcon.iconset")
try files.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? files.removeItem(at: workFolder) }

for points in [16, 32, 128, 256, 512] {
    try pngData(pixels: points).write(to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    try pngData(pixels: points * 2).write(to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}

let iconutil = try Process.run(
    URL(fileURLWithPath: "/usr/bin/iconutil"),
    arguments: ["--convert", "icns", iconset.path, "--output", "AppIcon.icns"]
)
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }
print("Wrote AppIcon.icns")
