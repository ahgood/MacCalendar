---
name: verify
description: Drive the real MacCalendar menu bar app (macOS, SwiftUI MenuBarExtra) the way a user does, by clicking the menu bar icon and pressing panel controls through the Accessibility API, and capture proof. Use it to confirm a change to the calendar panel, month navigation, the footer, the right-click About view, or packaging actually works in the running app, not just in `swift test`.
---

# Verify MacCalendar

MacCalendar is a menu-bar-only app (`LSUIElement`, no Dock icon or main window). Its only surface is a calendar icon in the menu bar. Clicking it opens a 344pt-wide panel holding a month grid. Right-clicking it opens the same panel on a narrower About view. Everything is driven through `macal-ctl`, a compiled Swift helper. It talks to one isolated instance by PID through the macOS Accessibility API: it presses the real menu bar item and buttons, posts real key and wheel events, and reads the panel's accessibility tree.

The feature map in [`features/README.md`](features/README.md) is the source for what to verify and how. Read it before driving a feature.

## Requirements

- Run every command from the repo root (the directory holding `Package.swift`).
- **Accessibility permission** for the terminal app hosting the agent (`TERM_PROGRAM`, usually Terminal). Without it `open`, `menu`, `press`, `tree`, and `close` cannot work, and `doctor` fails. Only the user can grant it, in System Settings > Privacy & Security > Accessibility. Ask them; never try to script that pane.
- **Screen Recording** is optional. It only enables `shot`. Without it, the accessibility tree is the evidence.

## Helper

```
zsh .claude/skills/verify/scripts/macal-ctl <command> --run <run-dir> [options]
```

On first use, the wrapper compiles `scripts/macal-ctl.swift` to `.build/verify/macal-ctl`, and again whenever the source changes. If your permission mode blocks running the wrapper script, build and call the binary directly:

```
mkdir -p .build/verify && swiftc -swift-version 5 -O .claude/skills/verify/scripts/macal-ctl.swift -o .build/verify/macal-ctl
.build/verify/macal-ctl <command> --run <run-dir> ...
```

| Command | What it does |
|---|---|
| `launch [--locale en_GB]` | `swift build -c release`, assembles and ad-hoc signs `<run>/instance/MacCalendar.app` with `MCReleaseDate` stamped from the HEAD commit date as `scripts/bundle.sh` does, starts it with `open -n -g`, and waits for its menu bar icon. `--locale` passes `-AppleLocale` to change the week start and date formats. |
| `doctor` | Read-only health check (see below). |
| `open` | Presses the instance's menu bar icon (AXPress on its `AXMenuExtra`) and waits for the panel window. Shows the calendar when the panel was closed. |
| `close [--via esc\|icon\|right-click]` | Posts Esc to the instance (default), presses the icon again, or right-clicks the icon with a real mouse event, then waits for the panel to go away. Esc and icon work for the calendar and About. `right-click` works for About only and refuses on the calendar, because a right-click there swaps it to About. |
| `menu [--control]` | Right-clicks the center of the instance's menu bar icon with a real mouse event, or Control-clicks it with `--control`, waits for the panel to show About (a line containing `Version`), and puts the cursor back. A first click that gets no response is retried once and reported as `retried`. |
| `tree [--out f]` | Prints the menu bar icon line and the panel's accessibility tree, and optionally saves it. This is the main evidence. |
| `press --label "<text>"` | Presses the one panel control whose title, description, or help equals the text. It fails if the match is ambiguous. |
| `scroll --lines <n>` | Posts a mouse-wheel event to the instance. Negative means wheel down, which moves to the next month. |
| `scroll --pixels <n>` | Posts one precise scroll event with no gesture phase, as smooth-scroll mice and utilities send. Negative moves to the next month once the 24-point threshold is crossed. |
| `wait-text --text '<s>' [--timeout 3]` | Waits until a tree line contains `<s>`. Use it instead of `sleep`. |
| `shot --out f.png` | Screenshots the panel window. Needs Screen Recording. |
| `stop` | Quits the instance this run started, unregisters its copy from Launch Services, deletes `<run>/instance`, and keeps `<run>/evidence`. |

## Launch

```
R=.verify-artifacts/<feature>-$(date +%Y%m%d-%H%M%S)
zsh .claude/skills/verify/scripts/macal-ctl launch --run $R
```

The instance is ready when the command prints `ready pid=<n>`, which only happens after its menu bar icon is visible to Accessibility. A fresh release build takes about 10 to 60 seconds. `.verify-artifacts/` is gitignored.

**Isolation:** each run gets its own app copy under `$R/instance`, and every command matches on PID plus that bundle path. The user's own copy (in `/Applications`) can keep running alongside. Never drive or kill it. Two concurrent runs are fine as long as they use different `--run` dirs, but each adds another calendar icon to the menu bar.

## Doctor

```
zsh .claude/skills/verify/scripts/macal-ctl doctor --run $R
```

Run this first, and again whenever anything looks off. A healthy instance shows `instance ok` (PID and bundle path inside `$R`), `build ok` (version and binary timestamp), `accessibility ok`, `screen-unlocked ok`, and `menu-bar-icon ok Calendar`, plus the `panel` state and width. `screen-recording warn` is acceptable. The command exits non-zero when the instance is missing or Accessibility is not granted. If the binary timestamp predates your change, `stop` and `launch` again.

## Drive

Every command needs `--run $R`. A typical recipe:

```
mc() { zsh .claude/skills/verify/scripts/macal-ctl "$@"; }
mc open --run $R
mc press --run $R --label "Next month"
mc wait-text --run $R --text 'value="December 2026"'
mc tree --run $R --out $R/evidence/after-next.tree.txt
```

Stable handles, exactly as they appear in the tree:

- Menu bar icon: `AXMenuBarItem (AXMenuExtra) title="Calendar"`.
- Panel window: `AXWindow (AXSystemDialog)`, with `frame=x,y WxH` (width should be 344).
- Header: `AXButton desc="<weekday, month day>" help="Go to today"`. Press it with `--label "Go to today"`.
- Month title: `AXStaticText value="<Month Year>"`.
- Arrows: `--label "Previous month"`, `--label "Next month"`.
- Day cells: `AXStaticText desc="<Weekday, Month D, YYYY>"`. Today's cell also has `value="Today"`.
- Footer: `--label "Today"`. There is no Launch at login checkbox or Quit button in the footer.
- About (after `menu`): the same `AXWindow (AXSystemDialog)`, about 210pt wide, holding `AXStaticText value="MacCalendar"`, `value="Version <v>"`, `value="Released <date>"`, `--label "View on GitHub"`, `--label "Launch at login"` (`AXCheckBox`, value `0` or `1`), and `--label "Quit"`. Only one of the calendar and About is open at a time.

Check the exit code of every command. In a `{ ...; } | tee` block, `set -e` does not stop on failure, so read the log for `not in tree` or `no control` lines rather than trusting a final echo.

## Evidence

Write everything under `$R/evidence/`. It survives `stop`.

- Save a `tree --out` before and after each action. The diff (for example the month title or the today marker) is the proof. Also keep a log of the commands and their output: `{ ...; } 2>&1 | tee $R/evidence/<feature>.log`.
- Add `shot --out $R/evidence/<name>.png` when Screen Recording is granted. Without it, say in your report that the proof is tree-only.
- Exercise the user path: the icon press, button presses, wheel and key events. Never call app internals or add test hooks.
- Verify side effects separately. Quit means the process is gone: `doctor` reports `instance FAIL`. Launch at login means the About checkbox value after a reopen.
- Your report names the feature ID, the entry point used, and the evidence files. If an entry point could not be driven (for example a click outside the panel, which the harness cannot do safely), report it as not verified. Do not count a different path in its place.

## Cleanup

```
zsh .claude/skills/verify/scripts/macal-ctl stop --run $R
ls $R/evidence
```

`stop` quits only the PID recorded for this run, and only if its bundle path is inside `$R`. It then unregisters the copy from Launch Services, so the Apps panel does not keep listing it, and deletes `$R/instance`. `launch` does the same to a leftover instance. Evidence stays. Run `stop` after every failed attempt too. Never use `pkill`/`killall MacCalendar`, because that would kill the user's own copy. Delete old `.verify-artifacts/` runs only when the user asks.

## Gotchas

- **The panel closes when focus moves elsewhere** (a click outside it, or the user switching apps). That is correct behavior, but it can happen between two tool calls. Start each drive block with `open`. It is a no-op if the calendar is already open, and it refuses while About is showing, so run `close` first.
- **The panel keeps the month you navigated to until it closes.** The month resets to the current one only on reopen, so assert from the state you actually left the panel in.
- **Launch at login is shared with the user's real copy.** `SMAppService.mainApp` is keyed by bundle ID, so toggling the About checkbox in a verification instance changes the user's real login item. Only toggle it with the user's permission, and restore the original value.
- `swift test` covers the grid math (`Tests/CalendarCoreTests`). This skill covers what the user sees. One doesn't replace the other.
