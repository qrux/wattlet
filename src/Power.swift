// The whole engine: run pmset twice and turn its text into the menu bar title.
import Foundation

enum Power {
    /// The pill color for a title, or nil for plain text ("Batt", "AC", "--").
    /// 140 W and up is cyan, 94 and up green, above 50 yellow, the rest red,
    /// and 15 or less is a black pill with red text.
    static func color(_ title: String) -> String? {
        guard title.hasSuffix("w"), let watts = Int(title.dropLast()) else { return nil }
        if watts >= 140 { return "cyan" }
        if watts >= 94 { return "green" }
        if watts > 50 { return "yellow" }
        return watts > 15 ? "red" : "black"
    }

    /// "Batt" on battery, "94w" on a charger, "AC" if pmset names no wattage.
    static func title(batt: String, ac: String) -> String {
        if batt.contains("'Battery Power'") { return "Batt" }
        for line in ac.split(separator: "\n") {
            let parts = line.split(separator: "=").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2, parts[0] == "Wattage", parts[1].hasSuffix("W"),
               let watts = Int(parts[1].dropLast()) {
                return "\(watts)w"
            }
        }
        return batt.contains("'AC Power'") ? "AC" : "--"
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

    static func currentTitle() -> String {
        title(batt: pmset("batt"), ac: pmset("ac"))
    }
}
