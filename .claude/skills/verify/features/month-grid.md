# Month grid

The panel shows a Windows-style month grid: a row of weekday initials, then six weeks of days. Days outside the displayed month are dimmed, and today has a filled accent circle. The week starts on the day the user's region uses, and the panel is as wide as a Notification Center column.

## Sub-features

- `grid-six-weeks` always shows 42 days, so the panel height never changes between months.
- `grid-outside-days` fills the first and last rows with days from the neighboring months.
- `grid-today` marks exactly one cell as today, and only when the current month is displayed.
- `grid-week-start` starts the week on Sunday or Monday according to the locale.
- `grid-width` makes the panel 344pt wide, matching Notification Center.

## How to get to it (user POV)

- Open the panel from the menu bar icon and look at the grid.
- Change System Settings > General > Language & Region > First day of week (or the region) and reopen the panel.

## Driving it with macal-ctl

Preconditions:

- Baseline preconditions hold, and the panel is open on the current month.

- **Six weeks.** Run `mc tree --run $R --out $R/evidence/grid.tree.txt`. Exactly 42 lines match `AXStaticText desc=".*, [0-9]{4}"`. Check with `grep -cE 'AXStaticText desc=".*, [0-9]{4}"' $R/evidence/grid.tree.txt`.
- **Today.** Exactly one line has `value="Today"`, and its `desc` equals today's date. Navigate to another month with `press --label "Next month"`. No line has `value="Today"`.
- **Outside days.** For November 2026 in en_US, the first day cell is `Sunday, November 1, 2026` and the last is `Saturday, December 12, 2026`.
- **Week start.** Stop, then run `mc launch --run $R --locale en_GB` and open. The weekday row reads `M T W T F S S`, and the first day cell is `Monday, 26 October 2026` (for November 2026).
- **Width.** The `AXWindow` line shows `344x<height>`. Also confirmed by `doctor` (`panel open, width 344`).
- **Proof.** Save `tree --out` files for the default locale and for `en_GB`. Add `shot` when Screen Recording is available, because the dimmed and accent colors are only visible in a screenshot.

## Gotchas

- The accessibility tree shows which cell is today and which days fall outside the month by their dates, but not their colors. Proving the accent circle or the dimming needs `shot`.
- `--locale` changes only the launched instance, never the user's settings. Do not change System Settings to test the week start.
- The "today" highlight moves at midnight and after wake from sleep. That cannot be driven quickly. Report it as not verified unless a run spans midnight.
- The grid math is also unit tested (`swift test`). Leap years and DST are covered there, not here.
