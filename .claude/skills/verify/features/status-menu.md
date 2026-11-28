# Status menu: about and quit

Right-clicking the calendar icon in the menu bar, or Control-clicking it, shows a small menu instead of the panel. It shows the app name, the version and build, and the release date as disabled lines. Below them are `View on GitHub`, which opens the project page in the browser, and `Quit MacCalendar` (Command-Q), which exits the app. A plain click still opens the panel. On first launch the icon sits as far right as macOS allows a third-party item.

## Sub-features

- `menu-open` opens the menu with a right-click on the icon.
- `menu-open-control` opens the menu with a Control-click on the icon.
- `menu-about` shows `MacCalendar`, `Version <version> (<build>)`, and `Released <Month D, YYYY>`. A bundle without a release date leaves that line out.
- `menu-github` opens https://github.com/ahgood/mac-calendar in the default browser.
- `menu-quit` exits the app, and the menu bar icon disappears.
- `menu-first-position` places a fresh install's icon rightmost among third-party items. A position the user dragged to wins.

## How to get to it (user POV)

- Right-click the calendar icon in the menu bar, or hold Control and click it.
- Click `View on GitHub` or `Quit MacCalendar`.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions hold, and the panel and menu are closed.

- **Open.** Run `mc menu --run $R`. It right-clicks the center of the instance's icon and prints `menu open`.
- **About lines.** Run `mc tree --run $R`. Under `status-item:` it shows an `AXMenu` holding `AXMenuItem title="MacCalendar" disabled`, `AXMenuItem title="Version <CFBundleShortVersionString> (<CFBundleVersion>)" disabled`, `AXMenuItem title="Released <date>" disabled`, then `AXMenuItem title="View on GitHub"` and `AXMenuItem title="Quit MacCalendar"`, with a disabled untitled `AXMenuItem` for each separator. `launch` stamps the release date from the HEAD commit date (`git log -1 --format=%cs`), as `scripts/bundle.sh` does.
- **Dismiss.** Run `mc close --run $R`. It prints `menu closed`, and the tree shows no `AXMenu`.
- **Quit.** Run `mc menu --run $R`, then `mc press --run $R --label "Quit MacCalendar"`. Then `mc doctor --run $R` reports `instance FAIL none for ...` and exits non-zero. Run `mc stop --run $R` afterwards anyway to delete the instance dir.
- **Proof.** Save the tree with the menu open, plus `doctor` output after Quit, into `$R/evidence/status-menu.log`.

## Gotchas

- `menu` posts a real right-click at the icon's screen position, so the cursor moves to the menu bar for a moment and is then put back. `menu-open-control` has no command. Report it as not verified unless it is driven by hand.
- `mc close` dismisses the menu with AXCancel. Esc posted to the instance did not always reach the open menu, so the harness does not use it.
- Never press `View on GitHub` without asking. It opens the user's browser. Without permission, report `menu-github` as not verified.
- `menu-first-position` cannot be checked with `launch`. Instances share the user's defaults domain (`local.maccalendar.MacCalendar`), so a position the user saved by dragging applies to them too. To check it, copy `build/MacCalendar.app` from `scripts/bundle.sh`, set a throwaway `CFBundleIdentifier` in the copy with PlistBuddy, re-sign it ad hoc, and open it. Its icon should land left of only the Control Center items and the clock. Quit that copy by its path and `defaults delete` the throwaway domain afterwards. Without this run, report it as not verified.
- Quit ends the instance. Verify it last in a run, or launch a fresh instance afterwards.
