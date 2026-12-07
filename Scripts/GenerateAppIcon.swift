import AppKit
import Foundation

guard CommandLine.arguments.count > 1 else { fatalError("Missing output path") }
let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)

// Use the original Folio artwork as the source, rather than drawing a substitute icon.
let repositoryRoot = output
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
let source = repositoryRoot.appendingPathComponent("Scripts/Assets/AppIcon.jpg")
guard let artwork = NSImage(contentsOf: source) else {
    fatalError("Could not load original Folio app icon at \(source.path)")
}

let size = 1024
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: false,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
), let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Could not create app icon bitmap")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = graphics
graphics.imageInterpolation = .high
artwork.draw(in: CGRect(x: 0, y: 0, width: size, height: size))
graphics.flushGraphics()
NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Could not encode original Folio app icon")
}
try png.write(to: output)
print("Installed original Folio app icon at \(output.path)")
