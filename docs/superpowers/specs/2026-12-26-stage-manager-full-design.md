# Full keeps the Stage Manager strip visible

Status: approved on 2026-12-26.

## Intent

When Stage Manager is on, the first Full shortcut fills the screen but keeps the strip of recent apps visible. The next press covers the strip. More presses alternate between the two sizes. The assumed reason is quick access to other apps next to a large window.

## Behavior

| Situation | Result of Full |
| --- | --- |
| Strip in use, window at any other size | Fill the area next to the strip |
| Strip in use, window fills the area next to the strip | Fill the visible screen |
| Strip in use, window fills the visible screen | Fill the area next to the strip |
| Stage Manager off, or recent apps set to hide | Fill the visible screen |

- The strip is on the left. When the Dock is on the left, the strip is on the right.
- Snap reads the settings on each press.
- Left and Right keep their sizes. After a fill next to the strip, they start at 1/2.

## Non-goals

- The macOS full screen mode that uses a separate Space.
- Room for the strip in Left and Right.
- A setting for the strip width.

## Constraints

- `NSScreen.visibleFrame` includes the strip, so Snap must reserve the width.
- The settings are in the `com.apple.WindowManager` and `com.apple.dock` preference domains. Apple does not document the Stage Manager keys. If a key is missing, Full works as it did before.

## Approaches

1. **Fixed strip width (selected).** Reserve about 190 points. It is simple and predictable. The width must be checked on a real screen.
2. **Measure the strip windows.** This follows the real width, but the strip moves off screen when a window covers it. The measurement is then not reliable.

## Left to the builder

- The exact width, after a check on screen.
- Names and code structure. Frame calculations stay in `SnapCore`, with tests.
