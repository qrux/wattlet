import Foundation

var failures = 0
func check(_ batt: String, _ ac: String, _ want: String) {
    let got = Power.title(batt: batt, ac: ac)
    if got != want { failures += 1; print("FAIL: wanted \(want), got \(got)") }
}
let onAC = "Now drawing from 'AC Power'\n -InternalBattery-0\t95%; AC attached; not charging present: true\n"
let onBatt = "Now drawing from 'Battery Power'\n -InternalBattery-0\t80%; discharging; 4:10 remaining present: true\n"
check(onAC, " Wattage = 94W\n Current = 4700mA\n Adapter Name = 140W USB-C Power Adapter\n", "94w")
check(onAC, " Wattage = 140W\n", "140w")
check(onBatt, "No adapter attached.\n", "Batt")
check(onBatt, " Wattage = 94W\n", "Batt")
check(onAC, "No adapter attached.\n", "AC")
check("", "", "--")
for (title, want) in [("140w", "cyan"), ("139w", "green"), ("94w", "green"), ("93w", "yellow"),
                      ("51w", "yellow"), ("50w", "red"), ("16w", "red"), ("15w", "black"), ("5w", "black")] {
    let got = Power.color(title)
    if got != want { failures += 1; print("FAIL: \(title) wanted \(want), got \(got ?? "plain")") }
}
for title in ["Batt", "AC", "--"] where Power.color(title) != nil { failures += 1; print("FAIL: \(title) has a pill") }
if failures > 0 { exit(1) }
print("OK: title and color tests pass")
