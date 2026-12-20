// Render an offscreen comparison. This process never installs an icon or opens a window.
import AppKit

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

func image(_ file: String) -> NSImage {
  guard let img = NSImage(contentsOfFile: file), img.isValid,
    img.size.width > 0, img.size.height > 0
  else { fail("Cannot read image: \(file)") }
  return img
}

let args = CommandLine.arguments
guard args.count >= 4, args.count.isMultiple(of: 2) else {
  fail("Usage: swift preview-icons.swift OUT.png ICON MARK [ICON MARK ...]")
}
let output = URL(fileURLWithPath: args[1])
guard output.pathExtension.lowercased() == "png" else { fail("Choose a new .png file.") }
let count = (args.count - 2) / 2
let size = NSSize(width: 640, height: 48 + 88 * count)
guard
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 2, pixelsHigh: Int(size.height) * 2,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
else { fail("Cannot allocate comparison sheet.") }
// The context takes its point-to-pixel transform from the rep at creation.
rep.size = size
guard let context = NSGraphicsContext(bitmapImageRep: rep) else {
  fail("Cannot create drawing context.")
}
NSGraphicsContext.current = context
context.imageInterpolation = .high

func label(_ text: String, _ x: CGFloat, _ y: CGFloat, _ color: NSColor) {
  let line = NSAttributedString(
    string: text,
    attributes: [
      .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
      .foregroundColor: color,
    ])
  line.draw(at: NSPoint(x: x, y: y - line.size().height / 2))
}

func draw(_ image: NSImage, at x: CGFloat, _ y: CGFloat, in box: NSSize, tint: NSColor? = nil) {
  let factor = min(box.width / image.size.width, box.height / image.size.height)
  let width = image.size.width * factor
  let height = image.size.height * factor
  let rect = NSRect(x: x - width / 2, y: y - height / 2, width: width, height: height)
  if let tint {
    // Apply color only to the mark's alpha, preserving holes and antialiased edges.
    let cg = context.cgContext
    cg.beginTransparencyLayer(auxiliaryInfo: nil)
    image.draw(in: rect)
    tint.setFill()
    rect.fill(using: .sourceIn)
    cg.endTransparencyLayer()
  } else {
    image.draw(in: rect)
  }
}

for dark in [false, true] {
  let left: CGFloat = dark ? 320 : 0
  let ink = NSColor(white: dark ? 0.96 : 0.10, alpha: 1)
  NSColor(white: dark ? 0.14 : 0.96, alpha: 1).setFill()
  NSRect(x: left, y: 0, width: 320, height: size.height).fill()
  label("Icon   64 / 32 pt", left + 38, size.height - 25, ink)
  label("Mark   20 × 16 pt", left + 180, size.height - 25, ink)
  for row in 0..<count {
    let y = size.height - CGFloat(88 * row + 84)
    label(String(row + 1), left + 14, y, ink)
    let icon = image(args[2 + row * 2])
    let mark = image(args[3 + row * 2])
    draw(icon, at: left + 68, y, in: NSSize(width: 64, height: 64))
    draw(icon, at: left + 133, y, in: NSSize(width: 32, height: 32))
    for x: CGFloat in [191, 235] {
      draw(mark, at: left + x, y, in: NSSize(width: 20, height: 16), tint: ink)
    }
    label("12:34", left + 251, y, ink)
  }
}
NSGraphicsContext.current = nil
guard let png = rep.representation(using: .png, properties: [:]) else {
  fail("PNG encoding failed.")
}
do {
  try png.write(to: output, options: .withoutOverwriting)
  print(output.path)
} catch {
  fail("Cannot write \(output.path): \(error.localizedDescription)")
}
