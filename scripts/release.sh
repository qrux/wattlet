#!/bin/bash
# Release Wattlet as a cask in qrux/tap. Run through `make release`, which
# builds and tests first. In order: check everything, sign a copy with the
# Developer ID, notarize and staple it, zip it, attach the zip to a release on
# the tap repo, then push the cask. Nothing public happens until every earlier
# step has passed.
#
# Each run works in its own new folder under dist/, so a failed run can simply
# be run again. The certificate's name is never printed.
set -euo pipefail

HERE=$(cd "$(dirname "$0")/.." && pwd)
SRC="$HERE/build/Wattlet.app"
TAP=qrux/homebrew-tap
PROFILE=${NOTARY_PROFILE:-treeflow-notary}
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$HERE/Info.plist")
TAG="wattlet-v$VERSION"

say() { echo "release: $*"; }
die() { echo "release: STOP: $*" >&2; exit 1; }

# --- checks ---
[ -d "$SRC" ] || die "no built app. Run: make release"
GH=$(command -v gh || true)
[ -n "$GH" ] || die "the GitHub command line tool (gh) is not on the PATH"
[ "$("$GH" api "repos/$TAP" --jq .permissions.push 2>/dev/null)" = true ] \
  || die "gh's active account can't push to $TAP. Run: gh auth switch --user qrux"
! "$GH" release view "$TAG" --repo "$TAP" >/dev/null 2>&1 \
  || die "release $TAG already exists. Raise the version in Info.plist for a new one."
ids=$(/usr/bin/security find-identity -v -p codesigning | /usr/bin/grep '"Developer ID Application: ' || true)
[ -n "${TEAM_ID:-}" ] && ids=$(printf '%s\n' "$ids" | /usr/bin/grep "($TEAM_ID)\"" || true)
n=$(printf '%s' "$ids" | /usr/bin/grep -c . || true)
[ "$n" = 1 ] || die "$n Developer ID Application certificates found; set TEAM_ID=<team id> to pick one."
HASH=$(printf '%s\n' "$ids" | /usr/bin/awk '{print $2}')
/usr/bin/xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1 \
  || die "the notary profile '$PROFILE' doesn't work"
say "checks passed for version $VERSION"

# --- sign a copy ---
/bin/mkdir -p "$HERE/dist"
OUT=$(/usr/bin/mktemp -d "$HERE/dist/$VERSION-$(/bin/date -u +%Y%m%dT%H%M%SZ)-XXXX")
APP="$OUT/Wattlet.app"
ZIP="$OUT/Wattlet-$VERSION.zip"
/usr/bin/ditto "$SRC" "$APP"
/usr/bin/codesign --force --timestamp --options runtime --sign "$HASH" "$APP"
/usr/bin/codesign --verify --deep --strict "$APP"
say "signed"

# --- notarize and staple ---
/usr/bin/ditto -c -k --keepParent "$APP" "$OUT/upload.zip"
say "uploading to Apple's notary service and waiting"
/usr/bin/xcrun notarytool submit "$OUT/upload.zip" --keychain-profile "$PROFILE" --wait --output-format json > "$OUT/notary-result.json" || true
/usr/bin/grep -q '"status" *: *"Accepted"' "$OUT/notary-result.json" \
  || die "Apple did not accept the app. See notary-result.json in the newest folder in dist/"
/usr/bin/xcrun stapler staple "$APP" >/dev/null
/usr/bin/xcrun stapler validate "$APP" >/dev/null
/usr/sbin/spctl --assess --type execute "$APP"
say "notarized and stapled, and Gatekeeper accepts it"

# --- package ---
/usr/bin/ditto -c -k --keepParent "$APP" "$ZIP"
SHA=$(/usr/bin/shasum -a 256 "$ZIP" | /usr/bin/awk '{print $1}')
"$GH" repo clone "$TAP" "$OUT/tap" -- -q
/bin/mkdir -p "$OUT/tap/Casks"
/usr/bin/sed -e "s/@VERSION@/$VERSION/g" -e "s/@SHA256@/$SHA/g" "$HERE/release/wattlet.rb.in" > "$OUT/tap/Casks/wattlet.rb"
/usr/bin/grep -qx '## Wattlet' "$OUT/tap/README.md" || /bin/cat "$HERE/release/tap-readme.md" >> "$OUT/tap/README.md"
/usr/bin/git -C "$OUT/tap" add README.md Casks/wattlet.rb
/usr/bin/git -C "$OUT/tap" commit -q -m "wattlet $VERSION"

# --- publish: the zip first, so the cask never points at a missing file ---
"$GH" release create "$TAG" "$ZIP" --repo "$TAP" --title "Wattlet $VERSION" \
  --notes "Menu bar item showing the charger's wattage."
/usr/bin/git -C "$OUT/tap" push -q origin HEAD
say "published. Install with: brew install --cask qrux/tap/wattlet"
