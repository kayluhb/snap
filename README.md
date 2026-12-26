# Snap

Snap is a small macOS menu bar app. It moves the active window to a part of the screen when you press a shortcut.

![A window moves to the right half, then to two thirds, one third, the left half and the full screen](docs/demo.gif)

## Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘⌥⇧F` | Fill the screen |
| `⌘⌥⇧←` | Move the window to the left side |
| `⌘⌥⇧→` | Move the window to the right side |

These actions are also in the Snap menu in the menu bar.

<img src="docs/menu.png" width="320" alt="The Snap menu, with the three actions and their shortcuts">

The first left or right shortcut makes the window half of the screen width. Press the same shortcut again to change the width. The widths are 1/2, 2/3 and 1/3, in that order.

If an app has a minimum or maximum window size, Snap cannot go past that limit.

Snap animates each move. If **Reduce Motion** is on in macOS, the window moves immediately.

## Requirements

- macOS 13 or later
- Xcode 16 or later, or a Swift 6 toolchain, to build the app

## Install

There is no download. Build the app from the source:

1. Clone the repository:

   ```sh
   git clone https://github.com/kayluhb/snap.git
   cd snap
   ```

2. Build the app:

   ```sh
   ./build.sh
   ```

3. Move `build/Snap.app` to your Applications folder.
4. Open Snap. macOS asks you to give Snap permission to control windows.
5. Give Snap the permission in System Settings.

To start Snap when you log in, select **Launch at Login** in the Snap menu.

### Permission

Snap uses the macOS Accessibility API to move windows. It cannot move windows without this permission. To open the correct settings page, select **Enable Snap…** in the Snap menu.

- On macOS 27.3 and later, the setting is in **Privacy & Security > System & App Protection Override**.
- On earlier versions, the setting is in **Privacy & Security > Accessibility**.

The build script does not use a developer certificate to sign the app. Thus, macOS can ask for the permission again after each build. If Snap is in the list but does not move windows, remove it from the list. Then add it again.

## Development

Run the tests:

```sh
swift test
```

| Path | Contents |
| --- | --- |
| `Sources/SnapCore` | The calculations for window frames and animation |
| `Sources/Snap` | The menu, the shortcuts and the code that moves windows |
| `Tests/SnapCoreTests` | The tests for `SnapCore` |
| `scripts/make-icon.swift` | The script that draws the app icon |

To change the icon, edit the script. Then run this command from the repository root:

```sh
swift scripts/make-icon.swift
```

## License

Snap has the [MIT license](LICENSE).
