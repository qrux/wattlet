// The whole engine: run pmset twice and turn its text into the menu bar title.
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

    /// The Mac is drawing more than the charger gives: there is a charger, and
    /// the battery is draining anyway.
    static func overdrawn(batt: String, ac: String) -> Bool {
        watts(ac) != nil && batt.contains("; discharging;")
    }

    /// "Batt" on battery, "94w" on a charger, "AC" if pmset names no wattage.
    static func title(batt: String, ac: String) -> String {
        if batt.contains("'Battery Power'") && !overdrawn(batt: batt, ac: ac) { return "Batt" }
        if let watts = watts(ac) { return "\(watts)w" }
        return batt.contains("'AC Power'") ? "AC" : "--"
    }

    static func current() -> (title: String, overdrawn: Bool) {
        let batt = pmset("batt"), ac = pmset("ac")
        return (title(batt: batt, ac: ac), overdrawn(batt: batt, ac: ac))
    }

    static func pmset(_ what: String) -> String {
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        task.arguments = ["-g", what]
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        do { try task.run() } catch { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}
