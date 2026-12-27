// Usage: swift make-icon.swift <output.png> <pixels>
import AppKit

let size = CGFloat(Int(CommandLine.arguments[2])!)
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                              samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                              bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
let context = NSGraphicsContext.current!.cgContext
context.scaleBy(x: size / 1024, y: size / 1024)

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

// Tile: sky above, road below.
context.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil))
context.clip()
context.setFillColor(color(0xBFD6E3)); context.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
context.setFillColor(color(0x17303F)); context.fill(CGRect(x: 0, y: 0, width: 1024, height: 292))

// Arm.
let arm = CGRect(x: 214, y: 478, width: 900, height: 150)
context.saveGState()
context.addPath(CGPath(roundedRect: arm, cornerWidth: 75, cornerHeight: 75, transform: nil))
context.clip()
context.setFillColor(color(0xFFFFFF)); context.fill(arm)
context.setFillColor(color(0xCF2734))
var x = arm.minX - 40
while x < arm.maxX {
    context.move(to: CGPoint(x: x, y: arm.minY))
    context.addLine(to: CGPoint(x: x + 110, y: arm.maxY))
    context.addLine(to: CGPoint(x: x + 230, y: arm.maxY))
    context.addLine(to: CGPoint(x: x + 120, y: arm.minY))
    context.closePath()
    x += 240
}
context.fillPath()
context.restoreGState()

// Post with lamp.
context.setFillColor(color(0x3C5564))
context.addPath(CGPath(roundedRect: CGRect(x: 212, y: 232, width: 172, height: 520), cornerWidth: 30, cornerHeight: 30, transform: nil))
context.fillPath()
context.setFillColor(color(0xFFFFFF)); context.fillEllipse(in: CGRect(x: 244, y: 610, width: 108, height: 108))
context.setFillColor(color(0xCF2734)); context.fillEllipse(in: CGRect(x: 262, y: 628, width: 72, height: 72))

try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
