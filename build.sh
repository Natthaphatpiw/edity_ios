#!/bin/zsh
# Compiles the app for the simulator and prints only what matters. Usage: ./build.sh [build folder]
cd "${0:a:h}"
D="${1:-$HOME/Library/Developer/Xcode/DerivedData/edity-cli}"
mkdir -p "$D"
env -u DEVELOPER_DIR xcodebuild -project Edity.xcodeproj -scheme Edity -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath "$D" ONLY_ACTIVE_ARCH=NO ARCHS=arm64 build > "$D/log.txt" 2>&1
grep -E "error:|\*\* BUILD" "$D/log.txt" | sed "s|$PWD/||" | sort -u | head -${LINES_MAX:-60}
echo "app: $D/Build/Products/Debug-iphonesimulator/Edity.app"
