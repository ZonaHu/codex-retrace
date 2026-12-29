import AppKit
import CoreGraphics
import ImageIO

func artwork(icon: Bool, scale: Int, path: String) {
  let w: CGFloat = icon ? 256 : 820
  let h: CGFloat = icon ? 256 : 200
  let W = Int(w) * scale
  let H = Int(h) * scale
  let c = CGContext(
    data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.translateBy(x: 0, y: CGFloat(H))
  c.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
  func rgb(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(
      red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
      blue: CGFloat(hex & 255) / 255, alpha: a)
  }
  func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Int) {
    c.setFillColor(rgb(color))
    c.fill(CGRect(x: x, y: y, width: w, height: h))
  }
  func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: Int, _ a: CGFloat = 1) {
    c.setFillColor(rgb(color, a))
    c.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
  }
  func polygon(_ pts: [CGFloat], _ color: Int) {
    c.beginPath()
    c.move(to: CGPoint(x: pts[0], y: pts[1]))
    for i in stride(from: 2, to: pts.count, by: 2) {
      c.addLine(to: CGPoint(x: pts[i], y: pts[i + 1]))
    }
    c.closePath()
    c.setFillColor(rgb(color))
    c.fillPath()
  }
  func line(
    _ x: CGFloat, _ y: CGFloat, _ X: CGFloat, _ Y: CGFloat, _ color: Int, _ sw: CGFloat = 1,
    _ a: CGFloat = 1
  ) {
    c.beginPath()
    c.move(to: CGPoint(x: x, y: y))
    c.addLine(to: CGPoint(x: X, y: Y))
    c.setLineWidth(sw)
    c.setStrokeColor(rgb(color, a))
    c.strokePath()
  }
  var seed: UInt64 = 23
  func rand() -> CGFloat {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1
    return CGFloat(seed >> 40) / 16_777_216
  }
  if icon {
    let p = CGPath(
      roundedRect: CGRect(x: 13, y: 13, width: 230, height: 230), cornerWidth: 54, cornerHeight: 54,
      transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -3), blur: 8, color: rgb(0x092a34, 0.28))
    c.addPath(p)
    c.fillPath()
    c.restoreGState()
    c.addPath(p)
    c.clip()
    c.translateBy(x: -556, y: 20)
    c.scaleBy(x: 1.04, y: 1.04)
  }
  let g = CGGradient(
    colorsSpace: nil, colors: [rgb(0xf5f0df), rgb(0xf9e6c9), rgb(0xffcb8c)] as CFArray,
    locations: [0, 0.65, 1])!
  c.drawLinearGradient(
    g, start: CGPoint(x: 507, y: 80), end: CGPoint(x: 800, y: 148),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
  let sun: CGFloat = icon ? 624 : 631
  circle(sun, 90, 59, 0xffb45d, 0.22)
  circle(sun, 90, 47, 0xffaf52, 0.38)
  circle(sun, 90, 37, 0xf67545)
  for i in 0..<16 {
    let x = rand() * 370 + 450
    let y = rand() * 58 + 24
    line(x, y, x + rand() * 85, y, 0xfffcdf, i % 3 == 0 ? 2 : 0.75, 0.72)
  }
  func ridge(_ color: Int, _ offset: CGFloat, _ amp: CGFloat, _ period: CGFloat, _ start: CGFloat) {
    var pts: [CGFloat] = [start, 260]
    for i in stride(from: Int(start), through: 835, by: 2) {
      let x = CGFloat(i)
      let y = offset + amp * (sin(x / period) + 0.37 * cos(x / 10) + 0.15 * sin(x / 4)) + rand() * 2
      pts += [x, y]
    }
    pts += [840, 260]
    polygon(pts, color)
  }
  ridge(0xe2bb8d, 121, 14, 26, 0)
  ridge(0x93b3a5, 127, 10, 24, 0)
  ridge(0x548e88, 136, 14, 40, 0)
  rect(0, 137, 850, 120, 0x287577)
  for _ in 0..<380 {
    let x = rand() * 490 + 342
    let y = rand() * 95 + 137
    line(x, y, x + rand() * 27, y, 0xa8d4b9, rand() * 1.3 + 0.2, rand() * 0.64)
  }
  for _ in 0..<65 {
    let y = rand() * 53 + 138
    let x = sun + (rand() - 0.5) * (y - 98) * 0.9
    line(x, y, x + rand() * 17, y, 0xffdb90, 1.1, rand() * 0.85)
  }
  polygon(
    [
      652, 166, 680, 148, 690, 130, 709, 118, 750, 115, 764, 105, 787, 103, 822, 83, 848, 238, 775,
      238, 729, 173,
    ], 0x194f53)
  polygon(
    [
      672, 157, 701, 121, 723, 118, 743, 117, 758, 107, 792, 107, 825, 82, 826, 108, 763, 119, 713,
      127,
    ], 0x788962)
  polygon([704, 151, 719, 128, 712, 155, 740, 134, 727, 162, 710, 157], 0x286266)
  let blue = 0x103940
  let red = 0xcf4c32
  for k in 0..<32 {
    let x = rand() * 68 + 761
    let y = 111 - (x - 766) * 0.34
    let t = rand() * 29 + 8
    for i in 0...2 {
      let a = y - t + CGFloat(i) * t * 0.22
      polygon(
        [x, a, x - t * 0.17, a + t * 0.58, x + t * 0.17, a + t * 0.58], k % 2 == 0 ? blue : 0x255956
      )
    }
  }
  c.saveGState()
  if icon {
    c.translateBy(x: 699, y: 121)
    c.scaleBy(x: 1.33, y: 1.33)
    c.translateBy(x: -728, y: -121)
  }
  polygon([714, 121, 722, 60, 735, 60, 742, 121], 0xfff5d9)
  polygon([730, 60, 735, 60, 742, 121, 734, 121], 0xe5bb93)
  polygon([718, 88, 720, 75, 737, 75, 738, 88], red)
  rect(716, 58, 24, 4, blue)
  rect(720, 45, 16, 13, blue)
  rect(722, 47, 10, 10, 0xffdc6c)
  polygon([717, 45, 728, 36, 739, 45], red)
  line(728, 32, 728, 39, blue, 1.6)
  circle(728, 31, 1.6, red)
  rect(724, 98, 4, 6, blue)
  rect(724, 66, 3, 5, blue)
  rect(723, 112, 6, 9, blue)
  rect(739, 105, 19, 14, 0xffeac5)
  polygon([736, 105, 744, 97, 755, 97, 762, 105], red)
  rect(748, 109, 4, 6, blue)
  c.restoreGState()
  for (x, y, s): (CGFloat, CGFloat, CGFloat) in [
    (573, 53, 0.9), (597, 41, 0.68), (561, 65, 0.54), (670, 24, 0.44),
  ] {
    polygon(
      [
        x - 10 * s, y - 3 * s, x - 4 * s, y - 3 * s, x, y, x + 4 * s, y - 5 * s, x + 11 * s,
        y - 7 * s, x + 4 * s, y - 3 * s, x, y + 3 * s, x - 4 * s, y - s,
      ], blue)
  }
  polygon(
    [
      456, 240, 475, 189, 509, 179, 524, 162, 553, 159, 591, 179, 647, 190, 698, 166, 719, 165, 750,
      146, 807, 138, 829, 124, 831, 254,
    ], blue)
  polygon(
    [
      501, 234, 603, 207, 643, 195, 682, 188, 704, 174, 738, 167, 768, 143, 804, 155, 821, 151, 821,
      245,
    ], 0x092f38)
  if !icon {
    let mist = CGGradient(
      colorsSpace: nil, colors: [rgb(0xf5f0df), rgb(0xf5f0df, 0.97), rgb(0xf5f0df, 0)] as CFArray,
      locations: [0, 0.46, 1])!
    c.drawLinearGradient(
      mist, start: CGPoint(x: 235, y: 0), end: CGPoint(x: 573, y: 0),
      options: .drawsBeforeStartLocation)
  }
  let ptr = c.data!.assumingMemoryBound(to: UInt8.self)
  for i in 0..<(W * H) where ptr[4 * i + 3] == 255 {
    let grain = Int((rand() - 0.5) * 12)
    for j in 0...2 { ptr[i * 4 + j] = UInt8(clamping: Int(ptr[i * 4 + j]) + grain) }
  }
  let dst = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(dst, c.makeImage()!, nil)
  CGImageDestinationFinalize(dst)
}
@main struct Art {
  static func main() {
    artwork(icon: false, scale: 2, path: "Coast.png")
    artwork(icon: true, scale: 4, path: "Mark.png")
  }
}
