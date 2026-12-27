// The pill: a capsule filled with the wattage's color, the text centered on it.
// The geometry is Usagelet's (24 points high, the height of the system's own
// pills).
import AppKit

func pillImage(_ text: String, color: String) -> NSImage {
    let (fill, ink): (NSColor, NSColor)
    switch color {
    // The two frames of the overdrawn blink.
    case "angry1": (fill, ink) = (NSColor(srgbRed: 0.62, green: 0, blue: 0, alpha: 1), .systemYellow)
    case "angry2": (fill, ink) = (NSColor(srgbRed: 1, green: 0.1, blue: 0.05, alpha: 1), .black)
    case "yellow": (fill, ink) = (.systemYellow, .black)
    case "red": (fill, ink) = (.systemRed, .white)
    default: (fill, ink) = (.black, .systemRed)
    }
    let height: CGFloat = 24
    let padding: CGFloat = 8
    let font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
    let label = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: ink])
    let size = label.size()
    let width = ceil(size.width) + 2 * padding
    let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
        fill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: height / 2, yRadius: height / 2).fill()
        label.draw(at: NSPoint(x: padding, y: (height - size.height) / 2))
        return true
    }
    image.isTemplate = false
    return image
}

/// Every pill side by side on a dark strip, written as a PNG at 4x.
func writeSheet(_ samples: [(String, String)], to path: String) {
    let pills = samples.map { pillImage($0.0, color: $0.1) }
    let gap: CGFloat = 12
    let width = pills.reduce(gap) { $0 + $1.size.width + gap }
    let size = NSSize(width: width, height: 24 + 2 * gap)
    let scale: CGFloat = 4
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
    bitmap.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSColor(white: 0.22, alpha: 1).setFill()
    NSRect(origin: .zero, size: size).fill()
    var x = gap
    for pill in pills {
        pill.draw(in: NSRect(x: x, y: gap, width: pill.size.width, height: pill.size.height))
        x += pill.size.width + gap
    }
    NSGraphicsContext.restoreGraphicsState()
    try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}
