import CoreGraphics

/// How far off a docked window may be. Terminals, for example, round their size to whole characters.
private let dockTolerance: CGFloat = 32

private func isNear(_ first: CGFloat, _ second: CGFloat) -> Bool {
    abs(first - second) <= dockTolerance
}

private func hasSameHeight(_ first: CGRect, _ second: CGRect) -> Bool {
    isNear(first.minY, second.minY) && isNear(first.maxY, second.maxY)
}

public enum SnapAction: UInt32, CaseIterable, Sendable {
    case full = 1
    case left
    case right

    /// The parts of the screen width that repeated left or right snaps cycle through, in order.
    private static let cycleFractions: [CGFloat] = [1 / 3, 1 / 2, 2 / 3]
    /// The width that Full keeps free for the Stage Manager strip. macOS does not report the real width.
    private static let stageStripWidth: CGFloat = 190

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
    /// `stageStripEdge` is the side of `area` with the Stage Manager strip, or nil when there is no strip.
    /// With a strip, `full` alternates between the area beside the strip and all of `area`.
    public func nextFrame(from current: CGRect, in area: CGRect, stageStripEdge: CGRectEdge? = nil) -> CGRect {
        let isBesideStrip = stageStripEdge.map { Self.fillsBesideStrip(current, in: area, stripEdge: $0) } ?? false
        if self == .full, let stageStripEdge, !isBesideStrip {
            return Self.areaBesideStrip(in: area, stripEdge: stageStripEdge)
        }
        guard !isBesideStrip, isDocked(current, in: area) else { return frame(in: area) }
        let steps = Self.cycleFractions.map { frame(in: area, fraction: $0) }
        // Compare widths instead of matching a step, because an app's minimum width can fall between steps.
        return steps.first { $0.width > current.width + dockTolerance } ?? steps[0]
    }

    private func isDocked(_ window: CGRect, in area: CGRect) -> Bool {
        guard Self.fillsOnlyHeight(window, of: area) else { return false }
        switch self {
        case .full: return false
        case .left: return isNear(window.minX, area.minX)
        case .right: return isNear(window.maxX, area.maxX)
        }
    }

    private static func areaBesideStrip(in area: CGRect, stripEdge: CGRectEdge) -> CGRect {
        area.divided(atDistance: stageStripWidth, from: stripEdge).remainder
    }

    /// Also true for a window that overlaps the strip because its minimum width is too large to fit beside it.
    private static func fillsBesideStrip(_ window: CGRect, in area: CGRect, stripEdge: CGRectEdge) -> Bool {
        let target = areaBesideStrip(in: area, stripEdge: stripEdge)
        let touchesFarEdge = stripEdge == .minXEdge
            ? isNear(window.maxX, area.maxX)
            : isNear(window.minX, area.minX)
        return touchesFarEdge && fillsOnlyHeight(window, of: area) && window.width >= target.width - dockTolerance
    }

    private static func fillsOnlyHeight(_ window: CGRect, of area: CGRect) -> Bool {
        hasSameHeight(window, area) && !isNear(window.width, area.width)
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

/// Whether a move changes only the width of a window and leaves its right edge in place.
public func movesOnlyLeftEdge(from start: CGRect, to target: CGRect) -> Bool {
    hasSameHeight(start, target) && isNear(start.maxX, target.maxX)
}

/// `frame` with a different width and the same right edge.
public func rightAligned(_ frame: CGRect, width: CGFloat) -> CGRect {
    CGRect(x: frame.maxX - width, y: frame.minY, width: width, height: frame.height)
}
