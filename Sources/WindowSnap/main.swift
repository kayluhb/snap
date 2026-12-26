import AppKit
import ServiceManagement
import SnapCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let loginItem = NSMenuItem(
        title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: ""
    )

    private let permissionItem = NSMenuItem(
        title: "", action: #selector(openPermissionSettings), keyEquivalent: ""
    )

    func applicationDidFinishLaunching(_: Notification) {
        buildMenu()
        _ = requestAccessibility()

        let failed = HotKeys.register { [weak self] in self?.snap($0) }
        guard !failed.isEmpty else { return }
        showAlert("Some shortcuts are unavailable", "Could not register: \(failed.map(\.title).joined(separator: ", ")).")
    }

    func menuWillOpen(_: NSMenu) {
        permissionItem.title = AXIsProcessTrusted() ? "Permission Settings…" : "Enable WindowSnap…"
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func buildMenu() {
        statusItem.button?.image = NSImage(
            systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "WindowSnap"
        )
        let menu = NSMenu()
        menu.delegate = self
        for action in SnapAction.allCases {
            let item = NSMenuItem(title: action.title, action: #selector(snapFromMenu), keyEquivalent: action.menuKey)
            item.keyEquivalentModifierMask = [.command, .option, .shift]
            item.tag = Int(action.rawValue)
            item.target = self
            menu.addItem(item)
        }
        menu.addItem(.separator())
        permissionItem.target = self
        menu.addItem(permissionItem)
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(NSMenuItem(title: "Quit WindowSnap", action: #selector(NSApplication.terminate), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    private func snap(_ action: SnapAction) {
        guard requestAccessibility() else { return }
        guard WindowMover.apply(action) else {
            NSSound.beep()
            return
        }
    }

    /// Returns whether access is granted. macOS shows its own prompt when it is not.
    private func requestAccessibility() -> Bool {
        // Literal value of kAXTrustedCheckOptionPrompt, which Swift 6 rejects as a mutable global.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    @objc private func snapFromMenu(_ sender: NSMenuItem) {
        guard let action = SnapAction(rawValue: UInt32(sender.tag)) else { return }
        snap(action)
    }

    @objc private func openPermissionSettings() {
        // On macOS 27.3 and later this opens System & App Protection Override, not Accessibility.
        let address = "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility"
        guard let url = URL(string: address), NSWorkspace.shared.open(url) else {
            showAlert(
                "Could not open System Settings",
                "Open Privacy & Security > System & App Protection Override and add WindowSnap."
            )
            return
        }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            showAlert("Could not change Launch at Login", error.localizedDescription)
        }
    }

    private func showAlert(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}

private extension SnapAction {
    var title: String {
        switch self {
        case .full: "Full"
        case .left: "Left Half"
        case .right: "Right Half"
        }
    }

    var menuKey: String {
        switch self {
        case .full: "f"
        case .left: "\u{F702}" // NSLeftArrowFunctionKey
        case .right: "\u{F703}" // NSRightArrowFunctionKey
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
