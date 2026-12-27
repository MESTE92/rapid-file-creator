import CoreGraphics
import Foundation
import RapidFileCore
import Testing

// Positions are top-left corners; y grows upwards, as on the Mac.
private let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
private let size = CGSize(width: 400, height: 200)
private let start = CGPoint(x: 300, y: 600)

private func topLeft(
    after previous: CGPoint?, start: CGPoint = start, size: CGSize = size, visible: CGRect = screen
) -> CGPoint {
    WindowCascade.topLeft(after: previous, start: start, size: size, visible: visible, step: 24)
}

@Test func firstWindowTakesTheStartAndTheNextOneFollowsThePrevious() {
    #expect(topLeft(after: nil) == start)
    #expect(topLeft(after: CGPoint(x: 100, y: 700)) == CGPoint(x: 124, y: 676))
}

@Test(arguments: [CGPoint(x: 590, y: 700), CGPoint(x: 100, y: 210)])
func cascadeStartsAgainAtTheTopWhenTheScreenEnds(previous: CGPoint) {
    #expect(topLeft(after: previous) == CGPoint(x: 24, y: 776))
}

@Test func windowIsMovedInsideTheScreen() {
    // Too low, for example after it has grown.
    #expect(topLeft(after: nil, start: CGPoint(x: 300, y: 150)) == CGPoint(x: 300, y: 200))
    #expect(topLeft(after: nil, start: CGPoint(x: -50, y: 900)) == CGPoint(x: 0, y: 800))
    #expect(topLeft(after: nil, start: CGPoint(x: 900, y: 600)) == CGPoint(x: 600, y: 600))
}

@Test func aWindowTooLargeForTheScreenKeepsItsTitleBarAndLeftEdge() {
    #expect(topLeft(after: nil, size: CGSize(width: 1200, height: 900)) == CGPoint(x: 0, y: 800))
}

@Test func secondScreenHasItsOwnBounds() {
    let second = CGRect(x: -1500, y: 200, width: 1500, height: 900)
    #expect(topLeft(after: CGPoint(x: -1000, y: 900), visible: second) == CGPoint(x: -976, y: 876))
    #expect(topLeft(after: CGPoint(x: -100, y: 900), visible: second) == CGPoint(x: -1476, y: 1076))
}

@Test func manyWindowsAllStayOnTheScreen() {
    var previous: CGPoint?
    for _ in 1...100 {
        let next = topLeft(after: previous)
        #expect(screen.contains(CGRect(x: next.x, y: next.y - size.height, width: size.width, height: size.height)))
        #expect(next != previous)
        previous = next
    }
}

@Test(arguments: [100.0, 200, 300])
func aWindowOverAnotherOneShowsBelowAndBesideIt(height: Double) {
    let other = CGRect(x: 300, y: 300, width: 300, height: 200)
    let point = WindowCascade.topLeft(
        over: other, size: CGSize(width: 300, height: height), visible: screen, step: 24)
    #expect(point.x == other.minX + 24)
    #expect(point.y <= other.maxY - 24)
    #expect(point.y - height <= other.minY - 24)
    // Not lower than needed.
    #expect(point.y == other.maxY - 24 || point.y - height == other.minY - 24)
}

@Test func aWindowOverOneAtTheEdgeStaysOnTheScreen() {
    let other = CGRect(x: 690, y: 0, width: 300, height: 200)
    let point = WindowCascade.topLeft(over: other, size: size, visible: screen, step: 24)
    #expect(screen.contains(CGRect(x: point.x, y: point.y - size.height, width: size.width, height: size.height)))
}
