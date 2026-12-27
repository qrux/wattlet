// The whole engine: run pmset (and ioreg, for the battery's current) and turn
// their text into the menu bar title.
import Foundation

enum Power {
    /// The pill color for a title, or nil for plain text. 94 W and up is plain,
    /// above 50 yellow, above 15 red, and the rest a black pill with red text.
    static func color(_ title: String) -> String? {
        guard title.hasSuffix("w"), let watts = Int(title.dropLast()), watts < 94 else { return nil }
        if watts > 50 { return "yellow" }
        return watts > 15 ? "red" : "black"
    }

    /// The charger's wattage from `pmset -g ac`, or nil.
    static func watts(_ ac: String) -> Int? {
        for line in ac.split(separator: "\n") {
            let parts = line.split(separator: "=").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2, parts[0] == "Wattage", parts[1].hasSuffix("W") {
                return Int(parts[1].dropLast())
            }
        }
        return nil
    }

    /// The battery's current in mA from ioreg, negative while it drains, or nil.
    /// ioreg prints a negative number as its unsigned 64-bit twin.
    static func milliamps(_ ioreg: String) -> Int? {
        for line in ioreg.split(separator: "\n") {
            let parts = line.split(separator: "=").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " |\t")) }
            if parts.count == 2, parts[0] == "\"Amperage\"", let raw = UInt64(parts[1]) {
                return Int(Int64(bitPattern: raw))
            }
        }
        return nil
    }

    /// The Mac is drawing more than the charger gives: there is a charger, and
    /// the battery is draining anyway. pmset can go on saying "not charging"
    /// while it helps out, so the battery's own current counts too. Under
    /// 100 mA is taken for noise.
    static func overdrawn(batt: String, ac: String, ioreg: String) -> Bool {
        watts(ac) != nil && (batt.contains("; discharging;") || (milliamps(ioreg) ?? 0) < -100)
    }

    /// "Batt" on battery, "94w" on a charger, "AC" if pmset names no wattage.
    static func title(batt: String, ac: String, ioreg: String = "") -> String {
        if batt.contains("'Battery Power'") && !overdrawn(batt: batt, ac: ac, ioreg: ioreg) { return "Batt" }
        if let watts = watts(ac) { return "\(watts)w" }
        return batt.contains("'AC Power'") ? "AC" : "--"
    }

    static func current() -> (title: String, overdrawn: Bool) {
        let batt = pmset("batt"), ac = pmset("ac")
        let ioreg = run("/usr/sbin/ioreg", ["-rn", "AppleSmartBattery", "-w0"])
        return (title(batt: batt, ac: ac, ioreg: ioreg), overdrawn(batt: batt, ac: ac, ioreg: ioreg))
    }

    static func pmset(_ what: String) -> String {
        run("/usr/bin/pmset", ["-g", what])
    }

    static func run(_ path: String, _ arguments: [String]) -> String {
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: path)
        task.arguments = arguments
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        do { try task.run() } catch { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}
