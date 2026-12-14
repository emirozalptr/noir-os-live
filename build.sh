#!/bin/zsh
set -e
cd "${0:A:h}"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang-cache"
export SWIFT_MODULE_CACHE_PATH="$PWD/.build/swift-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH" "$SWIFT_MODULE_CACHE_PATH"
app_path="${NOIR_BUILD_DIR:-${TMPDIR:-/tmp}/noir-os-live-build}/NOIR OS Live.app"
rm -rf "$app_path"
mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Resources"
cp Info.plist "$app_path/Contents/Info.plist"
swift make_icon.swift Assets/NOIR-OS.png "$app_path/Contents/Resources/NOIR.icns"
clang -O2 -c Thermal.c -o "$PWD/.build/Thermal.o"
clang -O2 -c Power.c -o "$PWD/.build/Power.o"
swiftc -O -framework AppKit -framework CoreGraphics -framework CoreLocation -framework IOKit "$PWD/.build/Thermal.o" "$PWD/.build/Power.o" main.swift Appearance.swift WeatherService.swift Telemetry.swift NoirView.swift AppDelegate.swift -o "$app_path/Contents/MacOS/NOIR-OS-Live"
# Synced folders may attach Finder metadata to newly created bundle files.
xattr -cr "$app_path"
codesign --force --options runtime --entitlements NOIR.entitlements --sign - "$app_path"
codesign --verify --deep --strict "$app_path"
echo "Built: $app_path"
