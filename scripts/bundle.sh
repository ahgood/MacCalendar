#!/bin/zsh
# Builds a universal (Apple silicon + Intel) release binary and wraps it in build/MacCalendar.app.
# Signs ad-hoc by default; set SIGN_IDENTITY="Developer ID Application: ..." to sign for distribution.
set -euo pipefail
cd "$(dirname "$0")/.."

arch_flags=(--arch arm64 --arch x86_64)
swift build -c release --product MacCalendar $arch_flags
bin="$(swift build -c release $arch_flags --show-bin-path)/MacCalendar"
app="build/MacCalendar.app"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/MacCalendar"
cp Resources/Info.plist "$app/Contents/Info.plist"
# A release builds the tagged commit, so its commit date is the release date shown in the menu.
if released=$(git log -1 --format=%cs 2>/dev/null); then
    /usr/libexec/PlistBuddy -c "Add :MCReleaseDate string $released" "$app/Contents/Info.plist"
fi
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"

floor=$(/usr/libexec/PlistBuddy -c "Print LSMinimumSystemVersion" Resources/Info.plist)
vtool -show-build "$app/Contents/MacOS/MacCalendar" | awk -v floor="$floor" '
    $1 == "minos" && $2 != floor { print "minos " $2 " does not match LSMinimumSystemVersion " floor; bad = 1 }
    $1 == "sdk" && $2 + 0 < 26 { print "sdk " $2 " is below 26, so macOS 26 would show the old design"; bad = 1 }
    END { exit bad }' >&2

identity="${SIGN_IDENTITY:--}"
if [[ $identity == - ]]; then
    codesign --force --sign - "$app"
else
    codesign --force --options runtime --timestamp --sign "$identity" "$app"
fi

echo "Built $app"
echo "Install (needed for Launch at login): cp -R $app /Applications/"
