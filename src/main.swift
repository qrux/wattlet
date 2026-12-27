// Wattlet: the charger's wattage in the menu bar. A thin wrapper for pmset.
import AppKit
import IOKit.ps

// Test mode shows nothing on screen: print the title and exit. WATTLET_SHEET
// also writes every pill to a PNG at that path, for looking at the colors.
let environment = ProcessInfo.processInfo.environment
if environment["WATTLET_TEST"] == "1" {
    let now = Power.current()
    print("title: \(now.title)")
    print("pill: \(now.overdrawn ? "angry" : Power.color(now.title) ?? "none")")
    if let path = environment["WATTLET_SHEET"] {
        writeSheet([("65w", "yellow"), ("30w", "red"), ("15w", "black"), ("30w", "angry1"), ("30w", "angry2")], to: path)
    }
    exit(0)
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let menu = NSMenu()
        menu.addItem(withTitle: "Quit Wattlet", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        refresh()

        // macOS says when the power source changes; the timer catches a charger
        // that settles on its wattage a little later.
        if let source = IOPSNotificationCreateRunLoopSource({ context in
            Unmanaged<AppDelegate>.fromOpaque(context!).takeUnretainedValue().refresh()
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
        let timer = Timer(timeInterval: 10, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
    }

    private var blink: Timer?
    private var frame = 0

    func refresh() {
        let now = Power.current()
        item.button?.setAccessibilityLabel(now.overdrawn ? "\(now.title), battery draining" : now.title)
        if now.overdrawn {
            show(now.title, color: frame == 0 ? "angry1" : "angry2")
            if blink == nil {
                let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                    guard let self else { return }
                    self.frame = 1 - self.frame
                    self.show(now.title, color: self.frame == 0 ? "angry1" : "angry2")
                }
                RunLoop.main.add(timer, forMode: .common)
                blink = timer
            }
        } else {
            blink?.invalidate()
            blink = nil
            show(now.title, color: Power.color(now.title))
        }
    }

    private func show(_ title: String, color: String?) {
        if let color {
            item.button?.title = ""
            item.button?.image = pillImage(title, color: color)
        } else {
            item.button?.image = nil
            item.button?.title = title
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
