import AppKit
import ApplicationServices
import SnapCore

/// Moves the focused window of the frontmost app through the Accessibility API.
@MainActor
enum WindowMover {
    // Chrome and Electron animate or ignore resizes while this attribute is on.
    private static let enhancedUserInterface = "AXEnhancedUserInterface"

    private static let animationDuration: TimeInterval = 0.25

    /// A window on its way to `target`.
    private struct Move {
        let app: AXUIElement
        let window: AXUIElement
        let start: CGRect
        let target: CGRect
        let area: CGRect
        let hadEnhancedUserInterface: Bool
        let startTime = CACurrentMediaTime()
        var actualSize: CGSize

        var keepsRightEdge: Bool { movesOnlyLeftEdge(from: start, to: target) }
    }

    private static var activeMove: Move?
    private static var timer: Timer?

    /// Returns false when there is no window that can be moved.
    static func apply(_ action: SnapAction) -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication,
              let primaryScreen = NSScreen.screens.first else { return false }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        guard let window = focusedWindow(of: appElement),
              isMovable(window),
              let start = frame(of: window) else { return false }

        // Mid-animation, count the window as already at its target, so quick repeated presses keep cycling.
        let current = stopActiveMove(continuingWith: window) ?? start
        let height = primaryScreen.frame.height
        let screens = NSScreen.screens
        let screenFrames = screens.map { flipped($0.frame, primaryScreenHeight: height) }
        let screenIndex = bestAreaIndex(for: current, in: screenFrames) ?? 0
        let area = flipped(screens[screenIndex].visibleFrame, primaryScreenHeight: height)

        let hadEnhancedUserInterface = attribute(enhancedUserInterface, of: appElement) as? Bool ?? false
        if hadEnhancedUserInterface { setEnhancedUserInterface(false, of: appElement) }
        let move = Move(
            app: appElement, window: window, start: start,
            target: action.nextFrame(from: current, in: area, stageStripEdge: StageManager.stripEdge), area: area,
            hadEnhancedUserInterface: hadEnhancedUserInterface, actualSize: start.size
        )
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            finish(move)
            return true
        }
        animate(move, framesPerSecond: screens[screenIndex].maximumFramesPerSecond)
        return true
    }

    private static func animate(_ move: Move, framesPerSecond: Int) {
        let timer = Timer(timeInterval: 1 / Double(max(framesPerSecond, 1)), repeats: true) { _ in
            // The timer runs on the main run loop.
            MainActor.assumeIsolated { step() }
        }
        activeMove = move
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    /// Progress follows the clock, so an app that is slow to resize skips steps but still ends on time.
    private static func step() {
        guard let move = activeMove else { return }
        let progress = (CACurrentMediaTime() - move.startTime) / animationDuration
        guard progress < 1 else {
            stopTimer()
            finish(move)
            return
        }
        let next = animatedFrame(from: move.start, to: move.target, progress: progress)
        // A window can start partly off screen. Including its start keeps it from jumping on the first step.
        let bounds = move.area.union(move.start)
        guard !move.keepsRightEdge else {
            // Whole points, so that rounding in the app does not move the right edge.
            let pinned = rightAligned(move.target, width: next.width.rounded())
            activeMove?.actualSize = resizeKeepingRightEdge(move, to: pinned, in: bounds)
            return
        }
        setPosition(adjustedOrigin(target: next, actualSize: move.actualSize, area: bounds), of: move.window)
        setSize(next.size, of: move.window)
        activeMove?.actualSize = frame(of: move.window)?.size ?? next.size
    }

    /// Stops the running animation. Returns its target if it was moving `window`; any other window jumps to its target.
    private static func stopActiveMove(continuingWith window: AXUIElement) -> CGRect? {
        guard let move = activeMove else { return nil }
        stopTimer()
        guard CFEqual(move.window, window) else {
            finish(move)
            return nil
        }
        restoreEnhancedUserInterface(after: move)
        return move.target
    }

    private static func stopTimer() {
        timer?.invalidate()
        timer = nil
        activeMove = nil
    }

    /// Puts the window exactly at its target.
    private static func finish(_ move: Move) {
        defer { restoreEnhancedUserInterface(after: move) }
        guard !move.keepsRightEdge else {
            _ = resizeKeepingRightEdge(move, to: move.target, in: move.area)
            return
        }
        // Size is set twice: macOS limits the first resize to what fits at the old position.
        setSize(move.target.size, of: move.window)
        setPosition(move.target.origin, of: move.window)
        setSize(move.target.size, of: move.window)

        guard let actual = frame(of: move.window) else { return }
        let origin = adjustedOrigin(target: move.target, actualSize: actual.size, area: move.area)
        guard origin != actual.origin else { return }
        setPosition(origin, of: move.window)
    }

    /// Changes the width while the right edge stays in place. Returns the size that the app accepted.
    /// Position and size change separately. In this order the right edge goes past `frame`, not short of it,
    /// so no gap shows between the two changes.
    private static func resizeKeepingRightEdge(_ move: Move, to frame: CGRect, in bounds: CGRect) -> CGSize {
        if frame.width > move.actualSize.width { setSize(frame.size, of: move.window) }
        setPosition(frame.origin, of: move.window)
        // When the window grows, macOS can limit the first resize to what fits at the old position.
        setSize(frame.size, of: move.window)

        guard let actual = self.frame(of: move.window) else { return frame.size }
        let aligned = rightAligned(frame, width: actual.width)
        let origin = adjustedOrigin(target: aligned, actualSize: actual.size, area: bounds)
        if origin != actual.origin { setPosition(origin, of: move.window) }
        return actual.size
    }

    private static func restoreEnhancedUserInterface(after move: Move) {
        guard move.hadEnhancedUserInterface else { return }
        setEnhancedUserInterface(true, of: move.app)
    }

    private static func setEnhancedUserInterface(_ isEnabled: Bool, of app: AXUIElement) {
        AXUIElementSetAttributeValue(app, enhancedUserInterface as CFString, isEnabled as CFBoolean)
    }

    private static func isMovable(_ window: AXUIElement) -> Bool {
        var isSettable = DarwinBoolean(false)
        let status = AXUIElementIsAttributeSettable(window, kAXPositionAttribute as CFString, &isSettable)
        return status == .success && isSettable.boolValue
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

    private static func setPosition(_ origin: CGPoint, of window: AXUIElement) {
        var origin = origin
        guard let value = AXValueCreate(.cgPoint, &origin) else { return }
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value)
    }

    // Fixed-size windows refuse this; they are still moved, so the result is not needed.
    private static func setSize(_ size: CGSize, of window: AXUIElement) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value)
    }
}
