import AppKit
import SwiftUI

// Nil in a record means the original painting. Files saved before 1.1 remain readable.
struct Light: Codable, Hashable {
  let season: Int
  let hour: Int
  var valid: Bool { (0...3).contains(season) && (0...3).contains(hour) }
  static func original(_ place: Int) -> Light {
    Light(season: [0, 2, 1, 1, 0, 3, 1, 2][place], hour: [0, 2, 1, 2, 0, 2, 3, 2][place])
  }
  static var hours: [String] {
    [tr("Dawn", "Рассвет"), tr("Day", "День"), tr("Dusk", "Сумерки"), tr("Night", "Ночь")]
  }
  static var seasons: [String] {
    [tr("Spring", "Весна"), tr("Summer", "Лето"), tr("Autumn", "Осень"), tr("Winter", "Зима")]
  }
  func caption(_ i: Int) -> String {
    // A small inscription for the season on each record sleeve.
    let verses = [
      [
        tr("Blossoms drift past the bridge", "Лепестки плывут под мостом"),
        tr("A sail between green shores", "Парус между зелёных берегов"),
        tr("The river carries a maple leaf", "Река несёт кленовый лист"),
        tr("Snow on the far bank", "Снег на другом берегу"),
      ],
      [
        tr("A flowering branch by the book", "Цветущая ветка у книги"),
        tr("The garden turns a page", "Сад перелистывает страницу"),
        tr("A leaf kept between pages", "Лист на память между страниц"),
        tr("Frost traces the arch", "Иней по краю окна"),
      ],
      [
        tr("A meadow in the first wash", "Первая заливка луга"),
        tr("A brush full of summer", "Лето на кончике кисти"),
        tr("Ochre left on the palette", "На палитре осталась охра"),
        tr("White paper for the snow", "Вместо снега — белая бумага"),
      ],
      [
        tr("First flowers over the surf", "Первоцветы над прибоем"),
        tr("Salt on the wild grass", "Морская соль на травах"),
        tr("Copper along the headland", "Медный край мыса"),
        tr("Whitecaps and white roofs", "Пена волн и снег на крыше"),
      ],
      [
        tr("A lemon tree in bloom", "Цветёт лимонное дерево"),
        tr("A chair in the leaves", "Кресло в тени листвы"),
        tr("Amber beneath the glass", "Янтарь под стеклом"),
        tr("A garden inside winter", "Среди зимы — сад"),
      ],
      [
        tr("The hillside blooms again", "Склон за окном зацвёл"),
        tr("Pines beyond the open book", "Сосны за окном"),
        tr("Maples warm the room", "Клёны согревают комнату"),
        tr("Snow beyond the firelight", "За окном ложится снег"),
      ],
      [
        tr("Wildflowers on the way up", "Цветы на тропе к куполу"),
        tr("Beyond the last ridge", "За последним хребтом"),
        tr("Copper dome, copper hills", "Медный купол, медные горы"),
        tr("Silence above the snowline", "Тишина над границей снегов"),
      ],
      [
        tr("The lake is open again", "Озеро снова открыто"), tr("Oars at rest", "Вёсла отдыхают"),
        tr("Leaves beside the boat", "Листья у борта"),
        tr("The lantern stays behind", "На причале остался фонарь"),
      ],
    ]
    return verses[i][season]
  }
  var title: String { Self.seasons[season] + " · " + Self.hours[hour] }
  func plate(_ index: Int) -> String { "P\(index / 4 + 1)S\(season)T\(hour)" }
}

// Cache only a small number of plates. An NSImage retains its own CGImage after eviction.
private let albumCache: NSCache<NSString, NSArray> = {
  let cache = NSCache<NSString, NSArray>()
  cache.countLimit = 5
  return cache
}()

func painting(_ index: Int, _ light: Light?) -> NSImage {
  guard let light, light.valid else { return paintings[index] }
  let key = light.plate(index)
  if let row = albumCache.object(forKey: key as NSString) {
    return row[index % 4] as! NSImage
  }
  let url = assets.appendingPathComponent("Seasons/" + key + ".png")
  guard
    let plate = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
  else { return paintings[index] }
  var row: [NSImage] = []
  for quadrant in 0..<4 {
    guard let piece = plate.cropping(to: panelRect(key, quadrant, plate.width, plate.height)) else {
      return paintings[index]
    }
    row.append(NSImage(cgImage: piece, size: NSSize(width: piece.width, height: piece.height)))
  }
  albumCache.setObject(row as NSArray, forKey: key as NSString)
  return row[index % 4]
}

func panelRect(_ key: String, _ q: Int, _ w: Int, _ h: Int) -> CGRect {
  // The mattes stop at the joining edges of each watercolor.
  let x = w / 2 - (w.isMultiple(of: 2) ? 1 : 0)
  let y = h / 2 - (key == "P2S2T1" || key == "P2S0T3" ? 1 : 0)
  let left = q.isMultiple(of: 2)
  let upper = q < 2
  return CGRect(x: left ? 0 : w - x, y: upper ? 0 : h - y, width: x, height: y)
}

struct SeasonPicker: View {
  @ObservedObject var m: Player
  @Environment(\.accessibilityReduceMotion) var reduce

  func strip(_ names: [String], _ icons: [String], _ current: Int?, _ tap: @escaping (Int) -> Void)
    -> some View
  {
    HStack(spacing: 6) {
      ForEach(names.indices, id: \.self) { i in
        let on = i == current
        Button {
          tap(i)
        } label: {
          VStack(spacing: 4) {
            Image(systemName: icons[i]).font(.system(size: 16))
            Text(names[i]).font(.system(size: 12, weight: .medium))
          }.frame(maxWidth: .infinity).frame(height: 51)
            .foregroundStyle(on ? paper : ink)
            .background(on ? tide : ink.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
      }
    }
  }

  var body: some View {
    let light = m.prefs.light
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text(m.place.title).font(.custom("Georgia", size: 23)).lineLimit(1)
        Spacer()
        Text(light?.title ?? tr("Original", "Оригинал"))
          .font(.custom("Georgia-Italic", size: 14)).foregroundStyle(ochre)
      }
      ZStack {
        Landscape(index: m.prefs.scene, light: light)
          .id(light).transition(.opacity)
      }.animation(reduce ? nil : .easeInOut(duration: 0.45), value: light)
        .frame(height: 219)
      strip(Light.hours, ["sunrise", "sun.max", "sunset", "moon.stars"], light?.hour, m.daylight)
      strip(Light.seasons, ["leaf", "sun.haze", "leaf.fill", "snowflake"], light?.season, m.season)
    }
  }
}
