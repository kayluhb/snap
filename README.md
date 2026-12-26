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

If Stage Manager is on, the first `⌘⌥⇧F` keeps the strip of recent apps visible. Press it again to cover the strip. More presses alternate between the two sizes. If Stage Manager hides the recent apps, the window always fills the screen.

If an app has a minimum or maximum window size, Snap cannot go past that limit.

Snap animates each move. If **Reduce Motion** is on in macOS, the window moves immediately.

## Install

Snap needs macOS 13 or later. It runs on Apple silicon and Intel. There are two ways to install it:

- [Download the app](#download-the-app). This is the fastest way, but macOS blocks the app the first time.
- [Build the app from source](#build-the-app-from-source). You need Xcode, but macOS does not block the app.

### Download the app

1. Download `Snap.zip` from the [latest release](https://github.com/kayluhb/snap/releases/latest).
2. Open the zip file. Then move Snap to your Applications folder.
3. Open Snap. macOS blocks it, because Apple did not notarize this app.
4. Close the message. Do not move Snap to the Trash.
5. Open **System Settings > Privacy & Security**.
6. Find the message about Snap, then click **Open Anyway**.
7. When macOS asks, give Snap the permission to control windows.

You do steps 3 to 6 one time for each download.

### Build the app from source

You need Xcode 16 or later.

1. Clone the repository:

   ```sh
   git clone https://github.com/kayluhb/snap.git
   cd snap
   ```

2. Optional: create a certificate in your login keychain. You do this step one time. Without the certificate, macOS can ask for the permission again after each build.

   ```sh
   ./scripts/create-signing-cert.sh
   ```

3. Build the app, install it in your Applications folder and open it:

   ```sh
   ./scripts/install.sh
   ```

4. When macOS asks, give Snap the permission to control windows.

To install a new version after you change the code, run `./scripts/install.sh` again. It replaces the installed copy. To build the app without installing it, run `./build.sh`.

### Start Snap when you log in

Select **Launch at Login** in the Snap menu.

### Permission

Snap uses the macOS Accessibility API to move windows. It cannot move windows without this permission. To open the correct settings page, select **Enable Snap…** in the Snap menu.

- On macOS 27.3 and later, the setting is in **Privacy & Security > System & App Protection Override**.
- On earlier versions, the setting is in **Privacy & Security > Accessibility**.

If Snap is in the list but does not move windows, remove it from the list. Then add it again.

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

To publish a release, change the version in `Info.plist`. Commit and push the change, then run `./scripts/release.sh`.

## License

Snap has the [MIT license](LICENSE).
