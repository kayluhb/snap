import CoreGraphics
import SnapCore
import Testing

private let start = CGRect(x: 0, y: 100, width: 400, height: 300)
private let target = CGRect(x: 800, y: 0, width: 800, height: 900)

@Test(arguments: [-0.5, 0])
func animationBeginsAtTheStartFrame(progress: CGFloat) {
    #expect(animatedFrame(from: start, to: target, progress: progress) == start)
}

@Test(arguments: [1, 1.7])
func animationEndsExactlyAtTheTarget(progress: CGFloat) {
    #expect(animatedFrame(from: start, to: target, progress: progress) == target)
}

@Test func animationSlowsDownTowardTheTarget() {
    let halfway = animatedFrame(from: start, to: target, progress: 0.5)

    #expect(halfway == CGRect(x: 700, y: 12.5, width: 750, height: 825))
}

@Test func animationKeepsASharedEdgeStill() {
    let half = CGRect(x: 800, y: 0, width: 800, height: 900)
    let quarter = CGRect(x: 1200, y: 0, width: 400, height: 900)

    let step = animatedFrame(from: half, to: quarter, progress: 0.3)

    #expect(abs(step.maxX - 1600) < 0.001)
    #expect(step.width < half.width)
}
