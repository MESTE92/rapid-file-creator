import CoreGraphics
import Foundation

/// Where the next of several windows goes, in AppKit coordinates (y grows upwards).
public enum WindowCascade {
    /// The first window takes `start`, every further one is shifted down and right from the
    /// previous one. At the edge of the screen the row begins again at the top left.
    public static func origin(
        after previous: CGPoint?, start: CGPoint, size: CGSize, visible: CGRect, step: CGFloat
    ) -> CGPoint {
        guard let previous else { return start }
        let next = CGPoint(x: previous.x + step, y: previous.y - step)
        if next.x + size.width <= visible.maxX && next.y >= visible.minY { return next }
        return CGPoint(x: visible.minX + step, y: visible.maxY - size.height - step)
    }
}
