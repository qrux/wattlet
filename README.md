# Wattlet

Your charger's wattage, in the menu bar.

That is the whole app. It exists because a bad cable or a dusty connector can
leave a Mac sipping 15 W from a 140 W charger without a word about it.

## Install

```
brew install --cask qrux/tap/wattlet
```

Apple silicon, macOS 13 or later. Signed and notarized. Quit it from its menu.

## What you'll see

| Menu bar | When |
|---|---|
| <img src="images/full.png" width="84" alt="140w in plain text"> | 94 W and up: plain text, nothing to worry about |
| <img src="images/good.png" width="84" alt="94w in plain text"> | still fine |
| <img src="images/yellow.png" width="84" alt="65w in a yellow pill"> | 51 to 93 W |
| <img src="images/red.png" width="84" alt="30w in a red pill"> | 16 to 50 W |
| <img src="images/black.png" width="84" alt="15w in a black pill with red text"> | 15 W or less: something is wrong |
| <img src="images/overdrawn.gif" width="84" alt="30w blinking red"> | the Mac is drawing more than the charger gives, so the battery is helping |
| <img src="images/batt.png" width="84" alt="Batt in plain text"> | on battery |

`AC` means external power with no wattage reported.

## Good to know

- The number is what the charger and the Mac have agreed on (`pmset -g ac`),
  not what the Mac is using, and it can be lower than the number printed on the
  charger.
- The blink comes from the battery's own current (`ioreg`), because `pmset`
  can keep saying "not charging" while the battery drains. The battery reports
  slowly, so the blink can start and stop up to a minute late.
- It checks every 10 seconds, and when the power source changes.

## Build

```
make app      # test, then build build/Wattlet.app
make burn     # load the CPU and GPU, to provoke the blink
make images   # redraw the pictures above
```

`make release` signs, notarizes and publishes; it needs the maintainer's
certificate, accounts and logging tool.

## License

Apache-2.0. See `LICENSE`.
