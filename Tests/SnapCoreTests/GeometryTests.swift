import CoreGraphics
import SnapCore
import Testing

private let area = CGRect(x: 100, y: 25, width: 1001, height: 800)

@Test func fullFillsTheArea() {
    #expect(SnapAction.full.frame(in: area) == area)
}

@Test func halvesCoverAnOddWidthWithoutGapOrOverlap() {
    let left = SnapAction.left.frame(in: area)
    let right = SnapAction.right.frame(in: area)

    #expect(left == CGRect(x: 100, y: 25, width: 500, height: 800))
    #expect(right == CGRect(x: 600, y: 25, width: 501, height: 800))
}

@Test func flippingTwiceReturnsTheOriginal() {
    let rect = CGRect(x: -500, y: 40, width: 300, height: 200)

    let once = flipped(rect, primaryScreenHeight: 900)

    #expect(once == CGRect(x: -500, y: 660, width: 300, height: 200))
    #expect(flipped(once, primaryScreenHeight: 900) == rect)
}

@Test func picksTheScreenWithTheLargestOverlap() {
    let screens = [CGRect(x: 0, y: 0, width: 1000, height: 800), CGRect(x: 1000, y: 0, width: 1000, height: 800)]

    #expect(bestAreaIndex(for: CGRect(x: 900, y: 0, width: 500, height: 500), in: screens) == 1)
    #expect(bestAreaIndex(for: CGRect(x: 750, y: 0, width: 500, height: 500), in: screens) == 0)
    #expect(bestAreaIndex(for: CGRect(x: 5000, y: 0, width: 500, height: 500), in: screens) == nil)
    #expect(bestAreaIndex(for: .zero, in: []) == nil)
}

@Test func oversizedWindowStaysOnScreen() {
    let target = SnapAction.right.frame(in: area)

    let wide = adjustedOrigin(target: target, actualSize: CGSize(width: 700, height: 800), area: area)
    let tooWide = adjustedOrigin(target: target, actualSize: CGSize(width: 2000, height: 800), area: area)

    #expect(wide == CGPoint(x: 401, y: 25))
    #expect(tooWide == area.origin)
}

private let rightThird = CGRect(x: 767, y: 25, width: 334, height: 800)
private let rightHalf = CGRect(x: 600, y: 25, width: 501, height: 800)
private let rightTwoThirds = CGRect(x: 433, y: 25, width: 668, height: 800)

@Test(arguments: [
    (rightThird, rightHalf),
    (rightHalf, rightTwoThirds),
    (rightTwoThirds, rightThird),
])
func rightCyclesWhenDockedRight(current: CGRect, expected: CGRect) {
    #expect(SnapAction.right.nextFrame(from: current, in: area) == expected)
}

@Test(arguments: [
    CGRect(x: 300, y: 100, width: 400, height: 300), // floating
    CGRect(x: 767, y: 300, width: 334, height: 300), // at the right edge, but not full height
    CGRect(x: 100, y: 25, width: 500, height: 800), // left half
    area, // full
    CGRect.zero,
])
func rightStartsAtHalfWhenNotDockedRight(current: CGRect) {
    #expect(SnapAction.right.nextFrame(from: current, in: area) == rightHalf)
}

@Test func rightCyclesPastAWindowThatCannotShrinkToAThird() {
    let minimumWidth = CGRect(x: 701, y: 25, width: 400, height: 800)

    #expect(SnapAction.right.nextFrame(from: minimumWidth, in: area) == rightHalf)
}

@Test func rightCyclesPastAMinimumWidthAboveHalf() {
    let minimumWidth = CGRect(x: 501, y: 25, width: 600, height: 800)

    #expect(SnapAction.right.nextFrame(from: minimumWidth, in: area) == rightTwoThirds)
}

@Test func rightCyclesWhenTheAppRoundsItsSizeDown() {
    let roundedHalf = CGRect(x: 600, y: 25, width: 494, height: 785)

    #expect(SnapAction.right.nextFrame(from: roundedHalf, in: area) == rightTwoThirds)
}

private let leftThird = CGRect(x: 100, y: 25, width: 333, height: 800)
private let leftHalf = CGRect(x: 100, y: 25, width: 500, height: 800)
private let leftTwoThirds = CGRect(x: 100, y: 25, width: 667, height: 800)

@Test(arguments: [
    (leftThird, leftHalf),
    (leftHalf, leftTwoThirds),
    (leftTwoThirds, leftThird),
])
func leftCyclesWhenDockedLeft(current: CGRect, expected: CGRect) {
    #expect(SnapAction.left.nextFrame(from: current, in: area) == expected)
}

@Test(arguments: [
    CGRect(x: 300, y: 100, width: 400, height: 300), // floating
    CGRect(x: 100, y: 300, width: 333, height: 300), // at the left edge, but not full height
    rightHalf,
    area, // full
    CGRect.zero,
])
func leftStartsAtHalfWhenNotDockedLeft(current: CGRect) {
    #expect(SnapAction.left.nextFrame(from: current, in: area) == leftHalf)
}

@Test(arguments: [area, leftHalf, rightHalf])
func fullDoesNotCycleWithoutAStageStrip(current: CGRect) {
    #expect(SnapAction.full.nextFrame(from: current, in: area) == area)
}

private let besideLeftStrip = CGRect(x: 290, y: 25, width: 811, height: 800)
private let besideRightStrip = CGRect(x: 100, y: 25, width: 811, height: 800)

@Test(arguments: [
    (CGRect(x: 300, y: 100, width: 400, height: 300), CGRectEdge.minXEdge, besideLeftStrip), // floating
    (CGRect.zero, .minXEdge, besideLeftStrip),
    (leftHalf, .minXEdge, besideLeftStrip),
    (rightTwoThirds, .minXEdge, besideLeftStrip),
    (besideLeftStrip, .minXEdge, area),
    (area, .minXEdge, besideLeftStrip),
    (rightHalf, .maxXEdge, besideRightStrip),
    (leftTwoThirds, .maxXEdge, besideRightStrip),
    (besideRightStrip, .maxXEdge, area),
    (area, .maxXEdge, besideRightStrip),
])
func fullAlternatesWhenThereIsAStageStrip(current: CGRect, stripEdge: CGRectEdge, expected: CGRect) {
    #expect(SnapAction.full.nextFrame(from: current, in: area, stageStripEdge: stripEdge) == expected)
}

@Test(arguments: [
    CGRect(x: 290, y: 25, width: 800, height: 785), // the app rounds its size down
    CGRect(x: 201, y: 25, width: 900, height: 800), // the app has a minimum width
])
func fullCoversTheStripWhenTheAppLimitsItsSize(current: CGRect) {
    #expect(SnapAction.full.nextFrame(from: current, in: area, stageStripEdge: .minXEdge) == area)
}

@Test func sidesStartAtHalfAfterFillingBesideTheStrip() {
    #expect(SnapAction.right.nextFrame(from: besideLeftStrip, in: area, stageStripEdge: .minXEdge) == rightHalf)
    #expect(SnapAction.left.nextFrame(from: besideRightStrip, in: area, stageStripEdge: .maxXEdge) == leftHalf)
}

@Test func sidesStillCycleWhenThereIsAStageStrip() {
    #expect(SnapAction.right.nextFrame(from: rightTwoThirds, in: area, stageStripEdge: .minXEdge) == rightThird)
    #expect(SnapAction.left.nextFrame(from: leftHalf, in: area, stageStripEdge: .minXEdge) == leftTwoThirds)
}

@Test(arguments: [
    (area, besideLeftStrip),
    (besideLeftStrip, area),
    (rightHalf, rightTwoThirds),
    (CGRect(x: 290, y: 25, width: 804, height: 785), area), // the app rounds its size down
])
func onlyTheLeftEdgeMovesWhenTheRightEdgeIsShared(start: CGRect, target: CGRect) {
    #expect(movesOnlyLeftEdge(from: start, to: target))
}

@Test(arguments: [
    (area, besideRightStrip),
    (leftHalf, area),
    (leftHalf, rightHalf),
    (CGRect(x: 701, y: 25, width: 400, height: 300), area), // at the right edge, but not full height
    (CGRect.zero, area),
])
func otherEdgesMoveToo(start: CGRect, target: CGRect) {
    #expect(!movesOnlyLeftEdge(from: start, to: target))
}

@Test(arguments: [(900, 201), (811, 290), (804, 297)] as [(CGFloat, CGFloat)])
func rightAlignedFrameKeepsTheRightEdge(width: CGFloat, expectedX: CGFloat) {
    let aligned = rightAligned(besideLeftStrip, width: width)

    #expect(aligned == CGRect(x: expectedX, y: 25, width: width, height: 800))
}
