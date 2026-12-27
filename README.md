# Wattlet

A menu bar item that shows the charger's wattage ("94w"), or "Batt" on
battery. It is a thin wrapper for `pmset`. Its menu has one item, Quit.

The wattage sits in a pill: cyan from 140 W, green from 94 W, yellow above
50 W, red from there down, and black with red text at 15 W or less. "Batt" is
plain text.

    make app    test, then build build/Wattlet.app

The wattage is `Wattage` from `pmset -g ac`: what the charger and the Mac have
agreed on, which can be less than the number printed on the charger. "AC" means
external power with no wattage reported.
