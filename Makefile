# Wattlet: the charger's wattage in the menu bar.
#
#   make app    test, then build build/Wattlet.app (ad-hoc, offline)
#   make test   run the title tests

HERE := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
APP  := $(HERE)/build/Wattlet.app

.PHONY: app test

test:
	mkdir -p $(HERE)/build
	cd $(HERE) && /usr/bin/swiftc -o build/tests src/Power.swift tests/main.swift
	$(HERE)/build/tests

# Built under a new name and renamed into place, never overwritten in place.
# The last step runs the app in test mode, which shows nothing on screen.
app: test
	rm -rf $(APP).new
	mkdir -p $(APP).new/Contents/MacOS
	cd $(HERE) && /usr/bin/swiftc -O -file-prefix-map $(HERE)=. -o $(APP).new/Contents/MacOS/Wattlet src/Power.swift src/Pill.swift src/main.swift
	cp $(HERE)/Info.plist $(APP).new/Contents/Info.plist
	rm -rf $(APP) && mv $(APP).new $(APP)
	cd / && env -i HOME=$$HOME PATH=/usr/bin:/bin WATTLET_TEST=1 $(APP)/Contents/MacOS/Wattlet
