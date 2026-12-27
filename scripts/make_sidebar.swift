import CoreGraphics
import Foundation

// Draws the sidebar glyph for drives, our own outline (black on transparent), as an
// 18x18 pt vector PDF.
// Usage: swift scripts/make_sidebar.swift App/Resources/DriveSidebarTemplate.pdf
var box = CGRect(x: 0, y: 0, width: 18, height: 18)
let ctx = CGContext(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, mediaBox: &box, nil)!
ctx.beginPDFPage(nil)
ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
ctx.setFillColor(CGColor(gray: 0, alpha: 1))
ctx.setLineWidth(1.3)
ctx.setLineJoin(.round)
// front of the drive
ctx.addPath(CGPath(roundedRect: CGRect(x: 1.75, y: 3.25, width: 14.5, height: 6), cornerWidth: 1.8, cornerHeight: 1.8, transform: nil))
ctx.strokePath()
// top, narrowing towards the back
ctx.move(to: CGPoint(x: 1.9, y: 8.2))
ctx.addLine(to: CGPoint(x: 4.4, y: 14.0))
ctx.addQuadCurve(to: CGPoint(x: 5.6, y: 14.75), control: CGPoint(x: 4.7, y: 14.75))
ctx.addLine(to: CGPoint(x: 12.4, y: 14.75))
ctx.addQuadCurve(to: CGPoint(x: 13.6, y: 14.0), control: CGPoint(x: 13.3, y: 14.75))
ctx.addLine(to: CGPoint(x: 16.1, y: 8.2))
ctx.strokePath()
// activity light
ctx.fillEllipse(in: CGRect(x: 11.8, y: 5.4, width: 1.8, height: 1.8))
ctx.endPDFPage()
ctx.closePDF()
