# Status menu: about, launch at login, and quit

Right-clicking the calendar icon in the menu bar, or Control-clicking it, opens the panel on About instead of the month. About reads like a menu, in the same background as the calendar. It shows the app name, the version, and the release date, then `View on GitHub`, which opens the project page in the browser and closes the panel, a `Launch at login` checkbox that adds MacCalendar to the macOS login items, and `Quit`, which exits the app. The calendar's footer holds only the `Today` button. The calendar and About share one panel, so only one is ever open. A right-click while the calendar is open swaps the panel to About in place, and a second right-click closes it. A plain click still opens the calendar, or closes whichever is open. On first launch the icon sits as far right as macOS allows a third-party item.

## Sub-features

- `menu-open` opens About with a right-click on the icon.
- `menu-open-control` opens About with a Control-click on the icon.
- `menu-about` shows `MacCalendar`, `Version <version>` with no build number, and `Released <Month D, YYYY>`. A bundle without a release date leaves that line out.
- `menu-one-open` keeps one panel: a right-click on the open calendar swaps it to About, and a right-click on About closes it.
- `menu-close` closes About with Esc, with a plain click on the icon, or with a right-click on the icon.
- `menu-github` opens https://github.com/ahgood/mac-calendar in the default browser and closes the panel.
- `menu-login-on` registers the app as a login item.
- `menu-login-off` removes the app from the login items.
- `menu-quit` exits the app, and the menu bar icon disappears.
- `footer-today-only` shows only `Today` in the calendar's footer, with no `Launch at login` or `Quit`.
- `menu-first-position` places a fresh install's icon rightmost among third-party items. A position the user dragged to wins.

## How to get to it (user POV)

- Right-click the calendar icon in the menu bar, or hold Control and click it.
- With the calendar open, right-click the icon. Right-click it again.
- Click `View on GitHub` or `Quit`, or tick or untick `Launch at login`.
- Check System Settings > General > Login Items to see the login item.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions hold, and the panel is closed.
- For the login-item sub-features: the user has agreed to this run touching their login items (see Gotchas). Record the starting value from the tree: `AXCheckBox desc="Launch at login" value="0|1"`.

- **Open.** Run `mc menu --run $R`. It right-clicks the center of the instance's icon and prints `about open`.
- **About lines.** Run `mc tree --run $R`. It shows one `AXWindow (AXSystemDialog)` about 210pt wide, holding `AXStaticText value="MacCalendar"`, `value="Version <CFBundleShortVersionString>"`, `value="Released <date>"`, `AXButton desc="View on GitHub"`, `AXCheckBox desc="Launch at login" value="0|1"`, and `AXButton desc="Quit"`, in that order. No line contains `(<CFBundleVersion>)`. `launch` stamps the release date from the HEAD commit date (`git log -1 --format=%cs`), as `scripts/bundle.sh` does.
- **Close.** Run `mc close --run $R`. It posts Esc and prints `closed`, and the tree shows `panel: closed`.
- **One open.** Run `mc open --run $R`, then `mc menu --run $R`. The tree shows one `AXWindow`, now holding `value="Version ..."` and no month title. Then run `mc close --run $R --via right-click`. It prints `closed`.
- **Back to the calendar.** After About closes, `mc open --run $R` shows the month grid in a 344pt window.
- **Login on.** Run `mc menu --run $R`, then `mc press --run $R --label "Launch at login"`, then `mc close --run $R` and `mc menu --run $R` again. The checkbox value reads `1`.
- **Login off.** Press it again, then close and reopen. The value reads `0`.
- **Restore.** Leave the checkbox at the starting value recorded in the preconditions.
- **Footer.** Run `mc open --run $R` and `mc tree --run $R`. The last line is `AXButton desc="Today"`, and `mc press --run $R --label "Launch at login"` fails with `no control labelled "Launch at login"`.
- **Quit.** Run `mc menu --run $R`, then `mc press --run $R --label "Quit"`. `press` prints `pressed ... (app exited)`, because the app exits before the Accessibility call returns. Then `mc doctor --run $R` reports `instance FAIL none for ...` and exits non-zero. Run `mc stop --run $R` afterwards anyway to delete the instance dir.
- **Proof.** Save the tree with About open, the tree after the swap, the trees before and after each login toggle, the footer tree, plus `doctor` output after Quit, into `$R/evidence/status-menu.log`.

## Gotchas

- `menu` and `close --via right-click` post a real right-click at the icon's screen position, so the cursor moves to the menu bar for a moment and is then put back. They need an unlocked screen. Drive `menu-open-control` with `mc menu --run $R --control`.
- `mc open` presses the icon through Accessibility rather than with a mouse event. A plain mouse click is what a user does, so for `menu-close` by plain click, report it as not verified unless it is driven by hand.
- Login item state is keyed by bundle ID (`local.maccalendar.MacCalendar`), so it is shared with the user's own installed copy. The checkbox in a verification instance shows the user's real state, and toggling it changes their real login items. Never toggle it without asking first, and always restore it.
- Registration can fail for an app that is not in `/Applications`. When it fails, the checkbox snaps back to the real state. A checkbox that will not stay ticked from `.verify-artifacts` means "not registered", not a UI bug. Confirm against System Settings with the user.
- Never press `View on GitHub` without asking. It opens the user's browser. Without permission, report `menu-github` as not verified.
- The hover highlight on `View on GitHub` and `Quit` (not `Launch at login`, which is a checkbox) shows only in a screenshot taken with the pointer over the row. The tree cannot show it.
- `menu-first-position` cannot be checked with `launch`. Instances share the user's defaults domain (`local.maccalendar.MacCalendar`), so a position the user saved by dragging applies to them too. To check it, copy `build/MacCalendar.app` from `scripts/bundle.sh`, set a throwaway `CFBundleIdentifier` in the copy with PlistBuddy, re-sign it ad hoc, and open it. Its icon should land left of only the Control Center items and the clock. Quit that copy by its path and `defaults delete` the throwaway domain afterwards. Without this run, report it as not verified.
- Quit ends the instance. Verify it last in a run, or launch a fresh instance afterwards.
