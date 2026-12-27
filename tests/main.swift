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
check(onAC, "No adapter attached.\n", "AC")
check("", "", "--")
let draining = "Now drawing from 'AC Power'\n -InternalBattery-0\t80%; discharging; (no estimate) present: true\n"
let thirty = " Wattage = 30W\n"
check(draining, thirty, "30w")
check(onBatt, thirty, "30w")
for (batt, ac, want) in [(draining, thirty, true), (onBatt, thirty, true), (onAC, thirty, false),
                         (onBatt, "No adapter attached.\n", false)] {
    if Power.overdrawn(batt: batt, ac: ac, ioreg: "") != want { failures += 1; print("FAIL: overdrawn should be \(want)") }
}
// The case pmset misses: "not charging" while the battery gives 1.3 A.
let helping = "      \"Amperage\" = 18446744073709550306\n"
let resting = "      \"Amperage\" = 0\n"
if Power.milliamps(helping) != -1310 { failures += 1; print("FAIL: milliamps") }
if !Power.overdrawn(batt: onAC, ac: thirty, ioreg: helping) { failures += 1; print("FAIL: helping battery not seen") }
if Power.overdrawn(batt: onAC, ac: thirty, ioreg: resting) { failures += 1; print("FAIL: resting battery seen as draining") }
if Power.overdrawn(batt: onBatt, ac: "No adapter attached.\n", ioreg: helping) { failures += 1; print("FAIL: plain battery is not overdrawn") }
for (title, want) in [("93w", "yellow"), ("51w", "yellow"), ("50w", "red"), ("16w", "red"),
                      ("15w", "black"), ("5w", "black")] {
    let got = Power.color(title)
    if got != want { failures += 1; print("FAIL: \(title) wanted \(want), got \(got ?? "plain")") }
}
for title in ["140w", "94w", "Batt", "AC", "--"] where Power.color(title) != nil {
    failures += 1; print("FAIL: \(title) has a pill")
}
if failures > 0 { exit(1) }
print("OK: title and color tests pass")
