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
}
