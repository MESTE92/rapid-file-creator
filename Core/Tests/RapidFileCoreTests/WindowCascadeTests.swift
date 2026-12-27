import Foundation
import RapidFileCore
import Testing

private let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
private let size = CGSize(width: 400, height: 200)
private let start = CGPoint(x: 300, y: 400)

private func origin(after previous: CGPoint?) -> CGPoint {
    WindowCascade.origin(after: previous, start: start, size: size, visible: screen, step: 24)
}

@Test func firstWindowTakesTheStartAndTheNextOneFollowsThePrevious() {
    #expect(origin(after: nil) == start)
    #expect(origin(after: CGPoint(x: 100, y: 500)) == CGPoint(x: 124, y: 476))
}

@Test(arguments: [CGPoint(x: 590, y: 400), CGPoint(x: 100, y: 10)])
func cascadeStartsAgainAtTheTopWhenTheScreenEnds(previous: CGPoint) {
    #expect(origin(after: previous) == CGPoint(x: 24, y: 576))
}
