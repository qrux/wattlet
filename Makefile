# Wattlet: the charger's wattage in the menu bar.
#
#   make app    test, then build build/Wattlet.app (ad-hoc, offline)
#   make test   run the title tests
#   make release   sign, notarize and publish the cask to qrux/tap (Q runs this)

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

# Release to qrux/tap. Uses Q's certificate, Apple account and GitHub sign-in,
# so Q runs it. Logged with the tool named by log= in .treeflow/project-type.
LOGTOOL := $(shell sed -n 's/^log=//p' $(HERE)/.treeflow/project-type 2>/dev/null)

.PHONY: release
release:
	@[ -n "$(LOGTOOL)" ] || { echo "No log= line in .treeflow/project-type yet." >&2; exit 2; }
	cd $(HERE) && $(LOGTOOL) -n $@ -- /bin/sh -c '$(MAKE) app && scripts/release.sh'

# Load the CPU and GPU to provoke the overdrawn blink. SECONDS_TO_BURN=60.
SECONDS_TO_BURN ?= 60

.PHONY: burn
burn:
	@mkdir -p $(HERE)/build
	@cd $(HERE) && /usr/bin/swiftc -O -parse-as-library -o build/burn src/Power.swift tools/burn.swift
	@$(HERE)/build/burn $(SECONDS_TO_BURN)

# Redraw the README's pictures (commit the result).
.PHONY: images
images:
	mkdir -p $(HERE)/build $(HERE)/images
	cd $(HERE) && /usr/bin/swiftc -O -parse-as-library -o build/images src/Power.swift src/Pill.swift tools/images.swift
	$(HERE)/build/images $(HERE)/images
