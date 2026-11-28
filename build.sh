#!/bin/bash
# Builds TouchTrap.app into ./build.
#   ./build.sh            build only
#   ./build.sh --run      build and launch from ./build
#   ./build.sh --install  build, copy to /Applications, and launch
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
BIN_DIR=$(swift build -c release --show-bin-path)

APP=build/TouchTrap.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/TouchTrap" "$APP/Contents/MacOS/TouchTrap"
cp Resources/Info.plist "$APP/Contents/Info.plist"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# Bundle the sounds, and remember where this project's Sounds folder lives so
# "Choose sound…" opens right there.
cp -R Sounds "$APP/Contents/Resources/Sounds"
/usr/libexec/PlistBuddy -c "Add :TTSoundsFolder string $(pwd)/Sounds" "$APP/Contents/Info.plist"
codesign --force --sign - --options runtime \
  --entitlements Resources/TouchTrap.entitlements "$APP" >/dev/null
echo "Built $APP"

case "${1:-}" in
  --run)
    pkill -x TouchTrap 2>/dev/null || true
    open "$APP"
    ;;
  --install)
    pkill -x TouchTrap 2>/dev/null || true
    rm -rf /Applications/TouchTrap.app
    cp -R "$APP" /Applications/TouchTrap.app
    echo "Installed /Applications/TouchTrap.app"
    open /Applications/TouchTrap.app
    ;;
esac
