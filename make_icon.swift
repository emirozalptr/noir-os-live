import AppKit

guard CommandLine.arguments.count == 3,
      let image = NSImage(contentsOfFile: CommandLine.arguments[1]) else {
    fatalError("Usage: make_icon.swift source.png output.icns")
}

func png(at pixels: Int) -> Data {
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels,
                                       pixelsHigh: pixels, bitsPerSample: 8,
                                       samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0,
                                       bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        fatalError("Could not create icon bitmap")
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels),
               from: .zero, operation: .copy, fraction: 1)
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        fatalError("Could not encode icon PNG")
    }
    return data
}

func appendLength(_ length: Int, to data: inout Data) {
    var value = UInt32(length).bigEndian
    withUnsafeBytes(of: &value) { data.append(contentsOf: $0) }
}

// ICNS stores PNG-encoded representations in length-prefixed type records.
let sizes: [(String, Int)] = [
    ("icp4", 16), ("icp5", 32), ("icp6", 64),
    ("ic07", 128), ("ic08", 256), ("ic09", 512), ("ic10", 1024)
]
let records = sizes.map { (type, pixels) in (type, png(at: pixels)) }
var icon = Data("icns".utf8)
appendLength(8 + records.reduce(0) { $0 + 8 + $1.1.count }, to: &icon)
for (type, pixels) in records {
    icon.append(contentsOf: type.utf8)
    appendLength(8 + pixels.count, to: &icon)
    icon.append(pixels)
}
try icon.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
