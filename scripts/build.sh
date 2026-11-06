#!/bin/bash
# Builds build/Warmth.app (release) and signs it with the Apple Development identity,
# so the login item keeps pointing at the same signed app across rebuilds.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product Warmth
BIN="$(swift build -c release --show-bin-path)/Warmth"

APP=build/Warmth.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/Info.plist"
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns" # made by scripts/make-icon.swift
fi
cp "$BIN" "$APP/Contents/MacOS/Warmth"

codesign --force --sign "Apple Development" "$APP"
echo "built $(pwd)/$APP"
