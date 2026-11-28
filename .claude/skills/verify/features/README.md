# MacCalendar verification map

This directory is the maintained source for verifying what a MacCalendar user sees and does. Read this index first, then use the matching feature file as the recipe. Commands below use `mc() { zsh .claude/skills/verify/scripts/macal-ctl "$@"; }` and a run dir `R=.verify-artifacts/<feature>-<timestamp>` (see `../SKILL.md`).

## Baseline preconditions

- Your terminal app has Accessibility permission. `mc doctor --run $R` reports `accessibility ok`.
- An instance started by this run: `mc launch --run $R` printed `ready pid=<n>`.
- `mc doctor --run $R` reports `instance ok` with a bundle path inside `$R`, and a binary timestamp newer than the change under test.
- The panel starts closed. Run `mc close --run $R` if `doctor` says `open`.
- Never drive or kill a MacCalendar process that this run did not launch.

## Driving conventions

- Start every drive block with `mc open --run $R`. The panel legitimately closes whenever focus moves elsewhere.
- Address controls by their accessibility label with `press --label`. Never use coordinates.
- Wait with `wait-text` on an exact tree fragment such as `'value="December 2026"'`. Do not use `sleep`.
- Expected dates are relative to the real current date. Work out the expected month titles from `date` before asserting.

## Proof and skip reporting

- Save a `tree --out $R/evidence/<step>.tree.txt` before and after the action. Tee the command log into `$R/evidence/<feature>.log`.
- Add `shot --out $R/evidence/<step>.png` when `doctor` shows `screen-recording ok`. Otherwise say the proof is tree-only.
- Record the feature ID and entry point for each artifact.
- Report an entry point you could not drive (a click outside the panel, a physical trackpad swipe) as not verified, with the reason. Never report it as covered by a different path.

## Feature entry contract

Each feature file starts with an H1 title and a paragraph describing the user-visible behavior. It then has exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with macal-ctl`, `Gotchas`. Keep implementation details out of the map. Name only user paths, stable handles, required state, commands, and observable proof.

## Features

- [Open and close the panel](./panel.md) covers the menu bar icon, Esc, clicking the icon again, and reopening on the current month.
- [Month navigation](./month-navigation.md) covers the arrows, the scroll wheel, the Today button, and the header date.
- [Month grid](./month-grid.md) covers the today marker, leading and trailing days, the six-week layout, locale week start, and panel width.
- [Footer: launch at login](./footer.md) covers the Launch at login checkbox and the absence of a Quit button.
- [Status menu: about and quit](./status-menu.md) covers the About view a right-click on the menu bar icon opens in the panel, its version and release date, View on GitHub, Quit, and the rule that only one of the calendar and About is open.
- [Packaging for sharing](./packaging.md) covers `scripts/package.sh` and the shareable DMG.
