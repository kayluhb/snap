import CoreGraphics

public enum SnapAction: UInt32, CaseIterable, Sendable {
    case full = 1
    case left
    case right

    /// The parts of the screen width that repeated left or right snaps cycle through, in order.
    private static let cycleFractions: [CGFloat] = [1 / 3, 1 / 2, 2 / 3]
    /// How far off a docked window may be. Terminals, for example, round their size to whole characters.
    private static let dockTolerance: CGFloat = 32

    /// The frame a window should fill inside `area`. Only `left` and `right` use `fraction`.
    public func frame(in area: CGRect, fraction: CGFloat = 1 / 2) -> CGRect {
        switch self {
        case .full: area
        case .left: area.divided(atDistance: (area.width * fraction).rounded(.down), from: .minXEdge).slice
        case .right: area.divided(atDistance: (area.width * (1 - fraction)).rounded(.down), from: .minXEdge).remainder
        }
    }

    /// The frame for a window that is now at `current`, in the same top-left coordinates as `area`.
    /// A window already docked on this side gets the next width in the cycle.
    public func nextFrame(from current: CGRect, in area: CGRect) -> CGRect {
        guard isDocked(current, in: area) else { return frame(in: area) }
        let steps = Self.cycleFractions.map { frame(in: area, fraction: $0) }
        // Compare widths instead of matching a step, because an app's minimum width can fall between steps.
        return steps.first { $0.width > current.width + Self.dockTolerance } ?? steps[0]
    }

    private func isDocked(_ window: CGRect, in area: CGRect) -> Bool {
        let isNear = { (first: CGFloat, second: CGFloat) in abs(first - second) <= Self.dockTolerance }
        let fillsHeight = isNear(window.minY, area.minY) && isNear(window.maxY, area.maxY)
        let fillsWidth = isNear(window.width, area.width)
        guard fillsHeight, !fillsWidth else { return false }
        switch self {
        case .full: return false
        case .left: return isNear(window.minX, area.minX)
        case .right: return isNear(window.maxX, area.maxX)
        }
    }
}

/// Converts between AppKit (bottom-left origin) and Accessibility (top-left origin) coordinates.
/// Both systems are anchored to the primary screen, so the conversion is its own inverse.
public func flipped(_ rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
    CGRect(x: rect.minX, y: primaryScreenHeight - rect.maxY, width: rect.width, height: rect.height)
}

/// Index of the area that contains most of `window`, or nil if it overlaps none of them.
public func bestAreaIndex(for window: CGRect, in areas: [CGRect]) -> Int? {
    let overlaps = areas.map { area in
        let overlap = area.intersection(window)
        return overlap.isNull ? 0 : overlap.width * overlap.height
    }
    guard let largest = overlaps.max(), largest > 0 else { return nil }
    return overlaps.firstIndex(of: largest)
}

/// Origin that keeps a window on screen when its minimum size is larger than `target`.
public func adjustedOrigin(target: CGRect, actualSize: CGSize, area: CGRect) -> CGPoint {
    CGPoint(
        x: max(area.minX, min(target.minX, area.maxX - actualSize.width)),
        y: max(area.minY, min(target.minY, area.maxY - actualSize.height))
    )
}
