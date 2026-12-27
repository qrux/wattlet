# Wattlet

A menu bar item that shows the charger's wattage ("94w"), or "Batt" on
battery. It is a thin wrapper for `pmset`, plus `ioreg` for
the battery's current, which `pmset` hides. Its menu has one item, Quit.

From 94 W up, and for "Batt", it is plain text. Below that it sits in a pill:
yellow above 50 W, red from there down, and black with red text at 15 W or
less. If the battery drains while a charger is attached, the pill blinks red. The
battery reports only every so often, so this can lag by up to a minute.

## Install

    brew install --cask qrux/tap/wattlet

Apple silicon, macOS 13 or later.

## Build

    make app    test, then build build/Wattlet.app

The wattage is `Wattage` from `pmset -g ac`: what the charger and the Mac have
agreed on, which can be less than the number printed on the charger. "AC" means
external power with no wattage reported.

## License

Apache-2.0. See `LICENSE`.
