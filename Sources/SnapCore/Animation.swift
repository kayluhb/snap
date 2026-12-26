import CoreGraphics

/// The frame to show at `progress`, from 0 to 1. The motion starts fast and slows down toward `target`.
public func animatedFrame(from start: CGRect, to target: CGRect, progress: CGFloat) -> CGRect {
    guard progress > 0 else { return start }
    guard progress < 1 else { return target }
    let remaining = (1 - progress) * (1 - progress) * (1 - progress)
    let blend = { (from: CGFloat, to: CGFloat) in to + (from - to) * remaining }
    return CGRect(
        x: blend(start.minX, target.minX),
        y: blend(start.minY, target.minY),
        width: blend(start.width, target.width),
        height: blend(start.height, target.height)
    )
}
