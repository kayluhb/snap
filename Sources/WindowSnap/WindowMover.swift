import AppKit
import ApplicationServices
import SnapCore

/// Moves the focused window of the frontmost app through the Accessibility API.
@MainActor
enum WindowMover {
    // Chrome and Electron animate or ignore resizes while this attribute is on.
    private static let enhancedUserInterface = "AXEnhancedUserInterface"

    /// Returns false when there is no window that can be moved.
    static func apply(_ action: SnapAction) -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let primaryScreen = NSScreen.screens.first else { return false }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        guard let window = focusedWindow(of: appElement),
              let current = frame(of: window) else { return false }

        let height = primaryScreen.frame.height
        let screens = NSScreen.screens
        let screenFrames = screens.map { flipped($0.frame, primaryScreenHeight: height) }
        let screenIndex = bestAreaIndex(for: current, in: screenFrames) ?? 0
        let area = flipped(screens[screenIndex].visibleFrame, primaryScreenHeight: height)

        return withoutEnhancedUserInterface(appElement) {
            move(window, to: action.nextFrame(from: current, in: area), in: area)
        }
    }

    private static func move(_ window: AXUIElement, to target: CGRect, in area: CGRect) -> Bool {
        // Size is set twice: macOS limits the first resize to what fits at the old position.
        setSize(target.size, of: window)
        guard setPosition(target.origin, of: window) else { return false }
        setSize(target.size, of: window)

        guard let actual = frame(of: window) else { return true }
        let origin = adjustedOrigin(target: target, actualSize: actual.size, area: area)
        guard origin != actual.origin else { return true }
        return setPosition(origin, of: window)
    }

    private static func withoutEnhancedUserInterface(_ app: AXUIElement, _ body: () -> Bool) -> Bool {
        let wasEnabled = attribute(enhancedUserInterface, of: app) as? Bool ?? false
        guard wasEnabled else { return body() }
        AXUIElementSetAttributeValue(app, enhancedUserInterface as CFString, kCFBooleanFalse)
        defer { AXUIElementSetAttributeValue(app, enhancedUserInterface as CFString, kCFBooleanTrue) }
        return body()
    }

    private static func attribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    private static func focusedWindow(of app: AXUIElement) -> AXUIElement? {
        guard let value = attribute(kAXFocusedWindowAttribute, of: app),
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private static func axValue(_ name: String, of element: AXUIElement) -> AXValue? {
        guard let value = attribute(name, of: element),
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        return (value as! AXValue)
    }

    private static func frame(of window: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let originValue = axValue(kAXPositionAttribute, of: window),
              let sizeValue = axValue(kAXSizeAttribute, of: window),
              AXValueGetValue(originValue, .cgPoint, &origin),
              AXValueGetValue(sizeValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    private static func setPosition(_ origin: CGPoint, of window: AXUIElement) -> Bool {
        var origin = origin
        guard let value = AXValueCreate(.cgPoint, &origin) else { return false }
        return AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value) == .success
    }

    // Fixed-size windows refuse this; they are still moved, so the result is not needed.
    private static func setSize(_ size: CGSize, of window: AXUIElement) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value)
    }
}
