# Month navigation

Inside the panel, the user moves between months the way the Windows clock flyout allows: with the up and down arrows next to the month title, or by scrolling over the panel. The Today button and the date header jump back to the current month.

## Sub-features

- `nav-next` moves forward one month with the down arrow.
- `nav-previous` moves back one month with the up arrow.
- `nav-scroll` moves one month per wheel notch. Wheel down goes to the next month, wheel up to the previous one. Each trackpad swipe moves at most one month.
- `nav-year-boundary` rolls December over to January of the next year, and January back to December.
- `nav-today-button` returns to the current month with the footer `Today` button.
- `nav-footer-today-only` shows only `Today` in the footer, on the right, with no `Launch at login` or `Quit`.
- `nav-header` returns to the current month by clicking the date at the top.

## How to get to it (user POV)

- Click the up arrow (`Previous month`) or the down arrow (`Next month`) to the right of the month title.
- Scroll the mouse wheel or swipe on the trackpad while the panel is open.
- Click `Today` in the footer.
- Click the long date at the top of the panel.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions hold. Run `mc open --run $R`, and the title shows the current month (below, November 2026 is used as "current").

- **Next.** Run `mc press --run $R --label "Next month"`. `wait-text --text 'value="December 2026"'` succeeds.
- **Previous.** Press `--label "Previous month"` twice. `wait-text --text 'value="October 2026"'` succeeds.
- **Wheel down.** Run `mc scroll --run $R --lines -1`. The title moves forward one month.
- **Wheel up.** Run `mc scroll --run $R --lines 3`. The title moves back exactly one month (one step per event, not per line).
- **Precise, no phase.** Run `mc scroll --run $R --pixels -40` three times, waiting for the title between runs. The title moves forward one month each time. Close, reopen, and run it once more. The title moves forward again.
- **Year boundary.** Press `Next month` until the title reads `January 2027`. The grid contains `desc="Friday, January 1, 2027"`.
- **Today button.** Run `mc press --run $R --label "Today"`. The title returns to the current month.
- **Footer holds only Today.** Run `mc tree --run $R`. The last line is `AXButton desc="Today"`, and `mc press --run $R --label "Launch at login"` fails with `no control labelled "Launch at login"`.
- **Header.** Navigate away, then run `mc press --run $R --label "Go to today"`. The title returns to the current month.
- **Proof.** Run `{ ...; } 2>&1 | tee $R/evidence/navigation.log`, with a `tree --out` at the far month (for example `January 2027`) and after the return to the current month.

## Gotchas

- `scroll --lines` sends one line-based wheel event, and `scroll --pixels` sends one precise event with no gesture phase. Real trackpad swipes are precise-delta gestures with phases, with a 24-point threshold and one step per gesture, and the harness cannot synthesize the phases. Report trackpad behavior as not verified unless it is tested by hand.
- The panel closes when focus moves, which can happen between separate shell commands. Run `open` and the steps that follow it in one command sequence.
- Natural scrolling is normalized in the app, so wheel down means the next month for every user. A synthetic event is never "inverted", so it does not exercise that branch.
- Navigation animates. Always `wait-text` rather than reading the tree right after `press`.
- The header label changes with the date and locale (`Friday, November 27` in en_US, `Friday 27 November` in en_GB). Press it by its help text, `Go to today`.
