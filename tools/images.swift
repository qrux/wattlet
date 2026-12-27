// make images: draw the README's pictures with the app's own pill code.
import AppKit
import ImageIO

@main
struct Images {
    static let size = NSSize(width: 84, height: 36)
    static let scale = 3

    /// One menu bar item on a dark strip: a pill, or plain text if color is nil.
    static func frame(_ title: String, _ color: String?) -> CGImage {
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor(white: 0.18, alpha: 1).setFill()
        NSRect(origin: .zero, size: size).fill()
        if let color {
            let pill = pillImage(title, color: color)
            pill.draw(in: NSRect(x: (size.width - pill.size.width) / 2, y: (size.height - pill.size.height) / 2,
                                 width: pill.size.width, height: pill.size.height))
        } else {
            let text = NSAttributedString(string: title, attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular),
                .foregroundColor: NSColor.white])
            text.draw(at: NSPoint(x: (size.width - text.size().width) / 2, y: (size.height - text.size().height) / 2))
        }
        NSGraphicsContext.restoreGraphicsState()
        return bitmap.cgImage!
    }

    static func write(_ frames: [CGImage], type: String, to path: String) {
        let url = URL(fileURLWithPath: path) as CFURL
        let out = CGImageDestinationCreateWithURL(url, type as CFString, frames.count, nil)!
        if frames.count > 1 {
            CGImageDestinationSetProperties(out, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        }
        for image in frames {
            CGImageDestinationAddImage(out, image, frames.count > 1
                ? [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.5]] as CFDictionary : nil)
        }
        if !CGImageDestinationFinalize(out) { print("images: could not write \(path)"); exit(1) }
    }

    static func main() {
        let dir = CommandLine.arguments[1]
        for (name, title) in [("full", "140w"), ("good", "94w"), ("yellow", "65w"), ("red", "30w"), ("black", "15w"), ("batt", "Batt")] {
            write([frame(title, Power.color(title))], type: "public.png", to: "\(dir)/\(name).png")
        }
        write([frame("30w", "angry1"), frame("30w", "angry2")], type: "com.compuserve.gif", to: "\(dir)/overdrawn.gif")
    }
}
