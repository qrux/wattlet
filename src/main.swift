// Wattlet: the charger's wattage in the menu bar. A thin wrapper for pmset.
import AppKit
import IOKit.ps

// Test mode shows nothing on screen: print the title and exit. WATTLET_SHEET
// also writes every pill to a PNG at that path, for looking at the colors.
let environment = ProcessInfo.processInfo.environment
if environment["WATTLET_TEST"] == "1" {
    let title = Power.currentTitle()
    print("title: \(title)")
    print("pill: \(Power.color(title) ?? "none")")
    if let path = environment["WATTLET_SHEET"] { writeSheet(["140w", "94w", "65w", "30w", "15w"], to: path) }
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

    func refresh() {
        let title = Power.currentTitle()
        if let color = Power.color(title) {
            item.button?.title = ""
            item.button?.image = pillImage(title, color: color)
        } else {
            item.button?.image = nil
            item.button?.title = title
        }
        item.button?.setAccessibilityLabel(title)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
