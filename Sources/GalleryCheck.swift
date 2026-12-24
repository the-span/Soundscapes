import AppKit
import SwiftUI

// Proof sheets are made with the same Landscape views as the playing window.
struct YearProof: View {
  let index: Int
  var body: some View {
    VStack(spacing: 5) {
      ForEach(0..<4, id: \.self) { s in
        HStack(spacing: 5) {
          ForEach(0..<4, id: \.self) { t in
            Landscape(index: index, light: Light(season: s, hour: t)).frame(width: 440, height: 220)
          }
        }
      }
    }.background(paper)
  }
}

struct PostcardProof: View {
  var body: some View {
    VStack(spacing: 6) {
      ForEach(0..<2, id: \.self) { row in
        HStack(spacing: 6) {
          ForEach(0..<2, id: \.self) { col in
            let i = row * 2 + col
            Landscape(index: 0, light: Light(season: i, hour: i))
              .frame(width: 800, height: 400)
          }
        }
      }
    }.background(paper)
  }
}

@MainActor func renderImage<V: View>(_ view: V, _ path: URL, scale: CGFloat = 1) throws {
  let renderer = ImageRenderer(content: view)
  renderer.scale = scale
  guard let cg = renderer.cgImage,
    let data = NSBitmapImageRep(cgImage: cg)
      .representation(using: .jpeg, properties: [.compressionFactor: 0.94])
  else { throw Problem.format }
  try data.write(to: path)
}

@MainActor func checkSeasons(_ path: URL) throws {
  let lib = Library(dir: path.appendingPathComponent("v1"))
  defer { try? FileManager.default.removeItem(at: lib.dir) }
  let m = Player(lib, testing: true)
  let ruBefore = russian
  defer { russian = ruBefore }
  russian = true
  let oldMix = Mix(id: UUID(), name: "2026", place: 2, levels: places[2].levels)
  var legacy = Settings()
  legacy.albums = [oldMix]
  try lib.write(legacy)
  let v1 = try Data(contentsOf: lib.url)
  guard !String(decoding: v1, as: UTF8.self).contains("\"light\""),
    try lib.load() == legacy
  else { throw Problem.format }
  m.prefs = legacy
  var seen = Set<Data>()
  for s in 0..<4 {
    for h in 0..<4 {
      try autoreleasepool {
        let light = Light(season: s, hour: h)
        m.pick(0)
        m.originalArt()
        m.change(0, 0.33)
        m.season(s)
        m.daylight(h)
        let first = m.prefs
        m.originalArt()
        m.daylight(h)
        m.season(s)
        guard m.prefs == first, first.light == light, first.levels[0] == 0.33 else {
          throw Problem.format
        }
        for i in places.indices {
          m.pick(i)
          let image = painting(i, m.prefs.light)
          let fitted = fittedPainting(i, light: light, in: CGSize(width: 900, height: 227))
          guard image !== paintings[i], m.prefs.light == light, m.prefs.valid,
            image.size.width >= 680, image.size.height >= 320,
            fitted.width <= 900.01, fitted.height <= 227.01,
            abs(fitted.width / fitted.height - image.size.width / image.size.height) < 0.0001,
            let src = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
          else {
            print("FAIL seasonal painting", i, s, h)
            throw Problem.format
          }
          let bitmap = NSBitmapImageRep(cgImage: src)
          var signature = Data()
          for y in 1...4 {
            for x in 1...6 {
              guard
                let color = bitmap.colorAt(x: x * src.width / 7, y: y * src.height / 5)?
                  .usingColorSpace(.deviceRGB)
              else { throw Problem.format }
              signature.append(UInt8(clamping: Int(color.redComponent * 255)))
            }
          }
          guard seen.insert(signature).inserted else { throw Problem.format }
        }
      }
    }
  }
  guard seen.count == 128 else { throw Problem.format }
  for i in places.indices {
    try autoreleasepool {
      try renderImage(YearProof(index: i), path.appendingPathComponent("Year-\(i).jpg"))
    }
  }
  try renderImage(PostcardProof(), path.appendingPathComponent("Four.jpg"))
  m.pick(0)
  try renderImage(
    DialogBox(m: m, dialog: .ambience).environment(\.colorScheme, .light),
    path.appendingPathComponent("SeasonPicker.jpg"), scale: 2)
  m.name = "Winter"
  m.save()
  let reopened = try lib.load()
  guard let winter = reopened.custom, winter.light == Light(season: 3, hour: 3) else {
    throw Problem.format
  }
  m.pick(winter.place, album: winter)
  m.season(0)
  m.reset()
  guard m.prefs == reopened else { throw Problem.format }
  m.pick(2, album: oldMix)
  guard m.prefs.light == nil, !m.prefs.changed else { throw Problem.format }
  m.daylight(3)
  m.pick(1)
  m.reset()
  guard m.prefs.light == nil, m.prefs.levels == places[1].levels else { throw Problem.format }
  m.pending?.cancel()
  print("PASS 128 unique views, order, record restore, legacy, original and reset")
}
