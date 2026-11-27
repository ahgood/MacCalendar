# Open and close the panel

Clicking the calendar icon in the menu bar opens a calendar panel directly under it. The panel closes on Esc, on a second click of the icon, or when the user clicks elsewhere. Each time it reopens, it shows the current month.

## Sub-features

- `panel-open` opens the panel from the menu bar icon.
- `panel-close-esc` closes the panel with Esc.
- `panel-close-icon` closes the panel by clicking the icon again.
- `panel-close-outside` closes the panel when the user clicks anywhere else.
- `panel-reopen-resets` reopens on the current month after the user navigated away.

## How to get to it (user POV)

- Click the calendar icon in the menu bar.
- Press Esc while the panel is open.
- Click the calendar icon again while the panel is open.
- Click outside the panel.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions from the README hold, and the panel is closed.

- **Open.** Click the icon. Run `mc open --run $R`. It prints `open`, and `mc tree --run $R` shows `AXWindow (AXSystemDialog) frame=... 344x...`.
- **Close with Esc.** Run `mc close --run $R`. It prints `closed`, and the tree's second line is `panel: closed`.
- **Close with the icon.** Reopen, then run `mc close --run $R --via icon`. The tree shows `panel: closed`.
- **Reopen resets the month.** Run `mc open --run $R`, `mc press --run $R --label "Next month"`, `mc close --run $R`, then `mc open --run $R`. `mc wait-text --run $R --text 'value="<current Month Year>"'` succeeds.
- **One click reopens after Esc.** After an Esc close, a single `mc open --run $R` prints `open`, not a timeout. That proves the icon's open/closed state stayed in sync.
- **Proof.** Save `tree --out` before opening, after opening, and after each close.

## Gotchas

- `panel-close-outside` cannot be driven safely, because a synthetic click elsewhere would land in the user's apps. Report it as not verified unless the user tests it by hand.
- If an unrelated click or app switch closes the panel between commands, that is `panel-close-outside` working, not a failure. Re-run `open`.
- The panel's x position follows the icon, which moves when other menu bar items change. Assert the width, not the position.
- Before the Esc fix, the panel ignored Esc entirely. `panel-close-esc` guards against that regression.
