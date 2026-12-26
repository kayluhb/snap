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

private let rightQuarter = CGRect(x: 850, y: 25, width: 251, height: 800)
private let rightHalf = CGRect(x: 600, y: 25, width: 501, height: 800)
private let rightThreeQuarters = CGRect(x: 350, y: 25, width: 751, height: 800)

@Test(arguments: [
    (rightQuarter, rightHalf),
    (rightHalf, rightThreeQuarters),
    (rightThreeQuarters, rightQuarter),
])
func rightCyclesWhenDockedRight(current: CGRect, expected: CGRect) {
    #expect(SnapAction.right.nextFrame(from: current, in: area) == expected)
}

@Test(arguments: [
    CGRect(x: 300, y: 100, width: 400, height: 300), // floating
    CGRect(x: 850, y: 300, width: 251, height: 300), // at the right edge, but not full height
    CGRect(x: 100, y: 25, width: 500, height: 800), // left half
    area, // full
    CGRect.zero,
])
func rightStartsAtHalfWhenNotDockedRight(current: CGRect) {
    #expect(SnapAction.right.nextFrame(from: current, in: area) == rightHalf)
}

@Test func rightCyclesPastAWindowThatCannotShrinkToAQuarter() {
    let minimumWidth = CGRect(x: 751, y: 25, width: 350, height: 800)

    #expect(SnapAction.right.nextFrame(from: minimumWidth, in: area) == rightHalf)
}

@Test func rightCyclesPastAMinimumWidthAboveHalf() {
    let minimumWidth = CGRect(x: 501, y: 25, width: 600, height: 800)

    #expect(SnapAction.right.nextFrame(from: minimumWidth, in: area) == rightThreeQuarters)
}

@Test func rightCyclesWhenTheAppRoundsItsSizeDown() {
    let roundedHalf = CGRect(x: 600, y: 25, width: 494, height: 785)

    #expect(SnapAction.right.nextFrame(from: roundedHalf, in: area) == rightThreeQuarters)
}

private let leftQuarter = CGRect(x: 100, y: 25, width: 250, height: 800)
private let leftHalf = CGRect(x: 100, y: 25, width: 500, height: 800)
private let leftThreeQuarters = CGRect(x: 100, y: 25, width: 750, height: 800)

@Test(arguments: [
    (leftQuarter, leftHalf),
    (leftHalf, leftThreeQuarters),
    (leftThreeQuarters, leftQuarter),
])
func leftCyclesWhenDockedLeft(current: CGRect, expected: CGRect) {
    #expect(SnapAction.left.nextFrame(from: current, in: area) == expected)
}

@Test(arguments: [
    CGRect(x: 300, y: 100, width: 400, height: 300), // floating
    CGRect(x: 100, y: 300, width: 250, height: 300), // at the left edge, but not full height
    rightHalf,
    area, // full
    CGRect.zero,
])
func leftStartsAtHalfWhenNotDockedLeft(current: CGRect) {
    #expect(SnapAction.left.nextFrame(from: current, in: area) == leftHalf)
}

@Test(arguments: [area, leftHalf, rightHalf])
func fullDoesNotCycle(current: CGRect) {
    #expect(SnapAction.full.nextFrame(from: current, in: area) == area)
}
