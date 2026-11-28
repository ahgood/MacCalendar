# Footer: launch at login

The panel footer holds a `Today` button and a checkbox that adds MacCalendar to the macOS login items. Quitting the app is in the About view that a right-click on the menu bar icon opens (see [status-menu.md](./status-menu.md)), not in the footer.

## Sub-features

- `footer-login-on` registers the app as a login item.
- `footer-login-off` removes the app from the login items.
- `footer-no-quit` shows no Quit button in the footer.

## How to get to it (user POV)

- Open the panel and tick or untick `Launch at login` in the footer.
- Check System Settings > General > Login Items to see the result.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions hold, and the panel is open.
- For the login-item sub-features: the user has agreed to this run touching their login items (see Gotchas). Record the starting value from the tree: `AXCheckBox desc="Launch at login" value="0|1"`.

- **No Quit in the footer.** Run `mc tree --run $R`. The last two lines are `AXButton desc="Today"` and `AXCheckBox desc="Launch at login"`, and `mc press --run $R --label "Quit"` fails with `no control labelled "Quit"`.
- **Login on.** Run `mc press --run $R --label "Launch at login"`, then close and reopen. The checkbox value reads `1`.
- **Login off.** Press it again, then close and reopen. The value reads `0`.
- **Restore.** Leave the checkbox at the starting value recorded in the preconditions.
- **Proof.** Save the tree before and after each toggle into `$R/evidence/footer.log`.

## Gotchas

- Login item state is keyed by bundle ID (`local.maccalendar.MacCalendar`), so it is shared with the user's own installed copy. Toggling it in a verification instance changes the user's real login items. Never toggle it without asking first, and always restore it.
- Registration can fail for an app that is not in `/Applications`. When it fails, the checkbox snaps back to the real state. A checkbox that will not stay ticked from `.verify-artifacts` means "not registered", not a UI bug. Confirm against System Settings with the user.
