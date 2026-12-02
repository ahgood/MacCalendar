# MacCalendar

A month calendar in the macOS menu bar. Click the calendar icon to see the current month, with today highlighted.

![The MacCalendar panel open below the menu bar](docs/screenshot.png)

## Install

MacCalendar needs macOS 14 or later.

1. Download the DMG from the [latest release](https://github.com/ahgood/mac-calendar/releases/latest).
2. Open the DMG and drag **MacCalendar** into **Applications**.
3. Open MacCalendar from Applications. When macOS says it can't verify the app, click **Done**.
4. Open **System Settings > Privacy & Security**, scroll down, and click **Open Anyway** next to MacCalendar.

The app is not notarized, so macOS asks for this approval once. To confirm that your download matches the release, run `shasum -a 256` on the DMG and compare the result with the checksum in the release notes.

## Use it

- Click the calendar icon in the menu bar to open the month.
- To change the month, click the up and down arrows, or scroll over the panel. Scrolling down shows the next month.
- To return to the current month, click **Today** or the date at the top.
- Press Esc to close the panel.
- Right-click the calendar icon to see the version and release date, open the project on GitHub, select **Launch at login** to start MacCalendar when you log in, or quit MacCalendar. This opens in the calendar's place, so only one of the two is open at a time. Right-click again or press Esc to close it.

The first day of the week and the date formats follow your region settings.

## Build from source

You need Xcode 26 or later.

```sh
swift test               # run the unit tests
zsh scripts/bundle.sh    # build build.noindex/MacCalendar.app, universal and ad-hoc signed
zsh scripts/package.sh   # build build.noindex/MacCalendar-<version>.dmg
```

To sign and notarize the DMG, set `SIGN_IDENTITY` and `NOTARY_PROFILE` before you run `scripts/package.sh`. The comment at the top of the script describes both.

To publish a release, push a tag such as `v1.1`. The `Release` workflow in `.github/workflows/release.yml` builds the DMG and attaches it to a new GitHub release.
