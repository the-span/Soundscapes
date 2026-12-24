import AppKit
import SwiftUI

let ink = Color(red: 0.105, green: 0.192, blue: 0.267)
let ochre = Color(red: 0.588, green: 0.342, blue: 0.145)
let paper = Color(red: 0.985, green: 0.968, blue: 0.927)
let tide = Color(red: 0.115, green: 0.365, blue: 0.41)
let rule = Color(red: 0.73, green: 0.64, blue: 0.52).opacity(0.5)
let numbers = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
// Keep every outer edge. Odd-sized plates have a shared seam in the middle.
let paintings: [NSImage] = (0..<8).map { i in
  let u = assets.appendingPathComponent("Plate\(i/4+1).png")
  guard let full = NSImage(contentsOf: u)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
  else { return NSImage() }
  let w = full.width / 2
  let h = full.height / 2
  let rect = CGRect(x: i % 2 * (full.width - w), y: (i / 2) % 2 * (full.height - h),
                    width: w, height: h)
  guard let piece = full.cropping(to: rect) else { return NSImage() }
  return NSImage(cgImage: piece, size: NSSize(width: w, height: h))
}

func paintingAspect(_ index: Int, _ light: Light? = nil) -> CGFloat {
  let size = painting(index, light).size
  return size.width > 0 && size.height > 0 ? size.width / size.height : 2
}

func fittedPainting(_ index: Int, light: Light? = nil, in bounds: CGSize) -> CGSize {
  let aspect = paintingAspect(index, light)
  let width = max(0, min(bounds.width, bounds.height * aspect))
  return CGSize(width: width, height: width / aspect)
}

struct Landscape: View {
  var index: Int
  var light: Light? = nil
  var body: some View {
    GeometryReader { g in
      let size = fittedPainting(index, light: light, in: g.size)
      Image(nsImage: painting(index, light)).resizable().interpolation(.high)
        .frame(width: size.width, height: size.height)
        .position(x: g.size.width / 2, y: g.size.height / 2)
    }.accessibilityHidden(true)
  }
}
struct Wordmark: View {
  var body: some View {
    HStack(spacing: 11) {
      Text("THE SPAN").font(.custom("Baskerville-SemiBold", size: 17)).tracking(3.4)
      Text("✦").foregroundStyle(ochre)
      Text("COMMONS").font(.system(size: 10, weight: .semibold)).tracking(2.4).foregroundStyle(
        ochre)
    }.fixedSize()
  }
}
struct Vinyl: View {
  @ObservedObject var m: Player
  @Environment(\.accessibilityReduceMotion) var reduce
  var body: some View {
    GeometryReader { g in
      let d = g.size.width
      ZStack {
        Circle().fill(
          AngularGradient(
            colors: [
              .black, ink, .black, Color(white: 0.28), .black, ink, .black, Color(white: 0.23),
              .black,
            ], center: .center)
        ).shadow(color: .black.opacity(0.48), radius: 12, x: 1, y: 7)
        Canvas { c, s in
          for i in 1...43 {
            let gap = CGFloat(i) * d * 0.0065
            c.stroke(
              Path(ellipseIn: CGRect(origin: .zero, size: s).insetBy(dx: gap, dy: gap)),
              with: .color(.white.opacity(i % 9 == 0 ? 0.39 : 0.115)),
              lineWidth: i % 9 == 0 ? 0.75 : 0.48)
          }
        }.allowsHitTesting(false)
        TimelineView(.animation(minimumInterval: 1 / 24, paused: !m.playing || reduce)) {
          tick in
          ZStack {
            Image(nsImage: painting(m.prefs.scene, m.prefs.light)).resizable().scaledToFill()
              .frame(width: d * 0.39, height: d * 0.39).clipShape(
              Circle())
            Circle().stroke(Color(red: 0.97, green: 0.80, blue: 0.5), lineWidth: 1.6).frame(
              width: d * 0.405, height: d * 0.405)
            Text("S O U N D S C A P E S").font(.system(size: d * 0.034, weight: .medium))
              .foregroundStyle(paper.opacity(0.92)).offset(y: -d * 0.25)
            Text("✦   " + numbers[m.prefs.scene] + "   ✦").font(
              .custom("Baskerville", size: d * 0.051)
            ).foregroundStyle(paper).offset(y: d * 0.25)
          }.rotationEffect(.degrees(reduce ? 0 : m.rotation(tick.date) * 360))
        }
        Circle().fill(ink).overlay(Circle().stroke(paper, lineWidth: 1)).frame(width: 7, height: 7)
        Circle().stroke(paper.opacity(0.75), lineWidth: 1)
      }
    }
  }
}
struct Level: View {
  let label: String
  let value: Double
  let update: (Double) -> Void
  var body: some View {
    GeometryReader { g in
      let x = CGFloat(value) * max(0, g.size.width - 12)
      ZStack(alignment: .leading) {
        Capsule().fill(ink.opacity(0.15)).frame(height: 3)
        Capsule().fill(tide).frame(width: 6 + x, height: 3)
        Circle().fill(value > 0 ? tide : paper).overlay(
          Circle().stroke(value > 0 ? paper : ink.opacity(0.45), lineWidth: 1.15)
        ).frame(width: 12, height: 12).offset(x: x)
      }.frame(maxHeight: .infinity).contentShape(Rectangle()).gesture(
        DragGesture(minimumDistance: 0).onChanged {
          update(Double(($0.location.x - 6) / max(1, g.size.width - 12)))
        })
    }.frame(height: 24).accessibilityElement().accessibilityLabel(label).accessibilityValue(
      "\(Int((value*100).rounded()))%"
    )
    .accessibilityAdjustableAction { d in update(value + (d == .increment ? 0.05 : -0.05)) }
  }
}
