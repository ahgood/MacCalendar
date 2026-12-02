# Packaging for sharing

A maintainer shares MacCalendar as a DMG. The DMG holds the app (universal: Apple silicon and Intel), an Applications shortcut to drag it onto, and, when it isn't notarized, a `How to open.txt` note explaining Gatekeeper's "Open Anyway" step.

## Sub-features

- `pkg-bundle` makes `scripts/bundle.sh` produce `build.noindex/MacCalendar.app` with the icon, `LSUIElement`, the release date, and an ad-hoc signature.
- `pkg-universal` makes the app binary contain both `arm64` and `x86_64`.
- `pkg-dmg` makes `scripts/package.sh` produce `build.noindex/MacCalendar-<version>.dmg` with the app, an Applications link, and the note.
- `pkg-devid` signs with a Developer ID and notarizes when `SIGN_IDENTITY` and `NOTARY_PROFILE` are set.

## How to get to it (user POV)

- Run `zsh scripts/package.sh` from the repo root and share the DMG it prints.
- Recipients double-click the DMG, drag MacCalendar to Applications, and open it.

## Driving it with macal-ctl

This feature is verified with shell tools rather than `macal-ctl`, and the installed app is then driven like any other instance.

Preconditions:

- Running `zsh scripts/package.sh` may be blocked by the agent permission mode. If so, ask the user to run `! zsh scripts/package.sh`.
- `bundle.sh` deletes and rebuilds `build.noindex/MacCalendar.app`. Ask the user to quit their own copy if it runs from `build.noindex/`.

- **Build.** Run `zsh scripts/package.sh`. The last line is `Packaged build.noindex/MacCalendar-<version>.dmg`.
- **Universal.** Run `lipo -archs build.noindex/MacCalendar.app/Contents/MacOS/MacCalendar`. It prints `x86_64 arm64`.
- **Release date.** Run `/usr/libexec/PlistBuddy -c 'Print MCReleaseDate' build.noindex/MacCalendar.app/Contents/Info.plist`. It prints the same date as `git log -1 --format=%cs`.
- **Signature.** Run `codesign -dv build.noindex/MacCalendar.app 2>&1 | grep -E 'Signature|Identifier'`. It shows `Signature=adhoc` and `Identifier=local.maccalendar.MacCalendar` (or a `Developer ID` authority for `pkg-devid`).
- **DMG contents.** Mount it read-only without Finder: `M=$(mktemp -d) && hdiutil attach -readonly -nobrowse -mountpoint $M build.noindex/MacCalendar-1.0.dmg && ls -la $M && cat "$M/How to open.txt"; hdiutil detach $M`. The listing shows `MacCalendar.app`, `Applications -> /Applications`, and `How to open.txt`.
- **App in the DMG is complete.** While it is mounted, `plutil -p $M/MacCalendar.app/Contents/Info.plist` shows `LSUIElement => true` and `CFBundleIconFile => "AppIcon"`, and `$M/MacCalendar.app/Contents/Resources/AppIcon.icns` exists. Behavior is verified through `launch`, which builds the same sources, not by running the DMG copy.
- **Proof.** Tee every command's output into `$R/evidence/packaging.log`.

## Gotchas

- `pkg-devid` cannot be verified without a Developer ID certificate. `security find-identity -v -p codesigning` lists none on this machine. Report it as not verified.
- Gatekeeper's first-open prompt only happens for downloaded (quarantined) files. A locally built DMG opens without it, so the "Open Anyway" flow is not tested here.
- Always `hdiutil detach` the mount, even after a failed check.
- On a Mac whose MDM sets `mount-controls` `harddisk-external` to `read-only` (check `/Library/Managed Preferences/com.apple.systemuiserver.plist`), every attached disk image mounts read-only, and `package.sh` fails with `hdiutil: create failed - Read-only file system`. No terminal setting changes that. Build the DMG with the `Release` workflow instead (`gh workflow run release.yml`), and verify the downloaded DMG with the checks above.
- The icon in Finder is cached. Its appearance is checked by eye, not by this recipe.
