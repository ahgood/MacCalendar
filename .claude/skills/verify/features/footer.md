# Footer: launch at login and quit

The app has no Dock icon or menu, so the panel footer is how a user controls the app itself. A checkbox adds MacCalendar to the macOS login items, and the Quit button exits the app.

## Sub-features

- `footer-quit` exits the app, and the menu bar icon disappears.
- `footer-login-on` registers the app as a login item.
- `footer-login-off` removes the app from the login items.

## How to get to it (user POV)

- Open the panel and click `Quit` in the footer.
- Open the panel and tick or untick `Launch at login` in the footer.
- Check System Settings > General > Login Items to see the result.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions hold, and the panel is open.
- For the login-item sub-features: the user has agreed to this run touching their login items (see Gotchas). Record the starting value from the tree: `AXCheckBox desc="Launch at login" value="0|1"`.

- **Quit.** Run `mc press --run $R --label "Quit"`. Then `mc doctor --run $R` reports `instance FAIL none for ...` and exits non-zero. The process is gone because the user quit it, not because of `stop`. Run `mc stop --run $R` afterwards anyway to delete the instance dir.
- **Login on.** Run `mc press --run $R --label "Launch at login"`, then close and reopen. The checkbox value reads `1`.
- **Login off.** Press it again, then close and reopen. The value reads `0`.
- **Restore.** Leave the checkbox at the starting value recorded in the preconditions.
- **Proof.** Save the tree before and after each toggle, plus `doctor` output after Quit, into `$R/evidence/footer.log`.

## Gotchas

- Login item state is keyed by bundle ID (`local.maccalendar.MacCalendar`), so it is shared with the user's own installed copy. Toggling it in a verification instance changes the user's real login items. Never toggle it without asking first, and always restore it.
- Registration can fail for an app that is not in `/Applications`. When it fails, the checkbox snaps back to the real state. A checkbox that will not stay ticked from `.verify-artifacts` means "not registered", not a UI bug. Confirm against System Settings with the user.
- Quit is the only feature that ends the instance. Verify it last in a run, or launch a fresh instance afterwards.
