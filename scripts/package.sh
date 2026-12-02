#!/bin/zsh
# Packages build.noindex/MacCalendar.app into build.noindex/MacCalendar-<version>.dmg for sharing.
#
# Ad-hoc signed by default. Unless the DMG is notarized, recipients approve it once in System
# Settings (see the "How to open" note placed in the DMG). For a DMG that opens without warnings, set:
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)"
#   NOTARY_PROFILE=<profile saved with `xcrun notarytool store-credentials`>
set -euo pipefail
cd "$(dirname "$0")/.."

zsh scripts/bundle.sh

version=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
dmg="build.noindex/MacCalendar-$version.dmg"
identity="${SIGN_IDENTITY:--}"
notary="${NOTARY_PROFILE:-}"
[[ $identity == - ]] && notary=""

staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
cp -R build.noindex/MacCalendar.app "$staging/"
ln -s /Applications "$staging/Applications"
if [[ -z $notary ]]; then
    cat > "$staging/How to open.txt" <<'EOF'
1. Drag MacCalendar into the Applications folder.
2. Open MacCalendar from Applications. macOS will say it can't verify the app; click Done.
3. Open System Settings > Privacy & Security, scroll down, and click "Open Anyway" next to MacCalendar.
4. A calendar icon appears in the menu bar. Click it to see the month.

Requires macOS 14 or later.
EOF
fi

rm -f "$dmg"
# On GitHub's macOS runners, XProtect scanning races the temporary volume hdiutil mounts, so
# create fails now and then with errors such as "Permission denied" or "No such file or directory".
# https://github.com/actions/runner-images/issues/7522
max_attempts=5
for (( attempt = 1; ; attempt++ )); do
    hdiutil create -volname "MacCalendar" -srcfolder "$staging" -format UDZO "$dmg" && break
    rm -f "$dmg"
    (( attempt < max_attempts )) || { echo "hdiutil create failed $attempt times, giving up" >&2; exit 1; }
    echo "hdiutil create failed (attempt $attempt of $max_attempts), retrying" >&2
    sleep $(( attempt * 5 ))
done

if [[ $identity != - ]]; then
    codesign --force --timestamp --sign "$identity" "$dmg"
    if [[ -n $notary ]]; then
        xcrun notarytool submit "$dmg" --keychain-profile "$notary" --wait
        xcrun stapler staple "$dmg"
    fi
fi

echo "Packaged $dmg"
