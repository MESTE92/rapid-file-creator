import CoreGraphics
import Foundation

/// Where the next of several windows goes. Positions are top-left corners in AppKit screen
/// coordinates (y grows upwards), because windows grow downwards from there.
public enum WindowCascade {
    /// The first window takes `start`, every further one is shifted down and right from the
    /// previous one. Where that would leave the screen, the row begins again at the top left.
    /// The window of the given size then lies inside `visible`, as far as it fits at all.
    public static func topLeft(
        after previous: CGPoint?, start: CGPoint, size: CGSize, visible: CGRect, step: CGFloat
    ) -> CGPoint {
        var point = start
        if let previous {
            point = CGPoint(x: previous.x + step, y: previous.y - step)
            if point.x + size.width > visible.maxX || point.y - size.height < visible.minY {
                point = CGPoint(x: visible.minX + step, y: visible.maxY - step)
            }
        }
        // The left edge and the title bar win if the window is larger than the screen.
        return CGPoint(
            x: max(visible.minX, min(point.x, visible.maxX - size.width)),
            y: min(visible.maxY, max(point.y, visible.minY + size.height)))
    }

    /// Top-left corner of a window that opens while `other` is still there: shifted right,
    /// with top and bottom edge both lower, so that the two do not read as one window.
    public static func topLeft(
        over other: CGRect, size: CGSize, visible: CGRect, step: CGFloat
    ) -> CGPoint {
        let previous = CGPoint(x: other.minX, y: min(other.maxY, other.minY + size.height))
        return topLeft(after: previous, start: previous, size: size, visible: visible, step: step)
    }
}
