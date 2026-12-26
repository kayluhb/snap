import CoreGraphics
import Foundation

/// Reads the Stage Manager settings. Apple does not document these keys; a missing key counts as off.
enum StageManager {
    private static let windowManagerDomain = "com.apple.WindowManager"
    private static let enabledKey = "GloballyEnabled"
    private static let hidesRecentAppsKey = "AutoHide"

    private static let dockDomain = "com.apple.dock"
    private static let dockOrientationKey = "orientation"
    private static let dockOnLeft = "left"

    /// The side of the screen with the strip of recent apps, or nil when macOS does not keep the strip visible.
    static var stripEdge: CGRectEdge? {
        let settings = UserDefaults(suiteName: windowManagerDomain)
        guard settings?.bool(forKey: enabledKey) == true,
              settings?.bool(forKey: hidesRecentAppsKey) != true else { return nil }
        let dockOrientation = UserDefaults(suiteName: dockDomain)?.string(forKey: dockOrientationKey)
        return dockOrientation == dockOnLeft ? .maxXEdge : .minXEdge
    }
}
