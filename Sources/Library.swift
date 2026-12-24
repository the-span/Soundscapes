import AVFoundation
import Foundation

let assets = Bundle.main.resourceURL!
var russian =
  Locale.preferredLanguages.first?.hasPrefix("ru") == true
  || (Locale.current.region?.identifier == "RU"
    && Locale.preferredLanguages.contains { $0.hasPrefix("ru") })
func tr(_ english: String, _ ru: String) -> String { russian ? ru : english }
struct Track {
  let file: String, icon: String, en: String, ru: String
  var name: String { tr(en, ru) }
  init(_ file: String, _ icon: String, _ en: String, _ ru: String) {
    self.file = file
    self.icon = icon
    self.en = en
    self.ru = ru
  }
}
let sounds = [
  Track("river", "water.waves", "River", "Река"), Track("wind", "wind", "Wind", "Ветер"),
  Track("bell", "bell", "Bell", "Колокол"), Track("rain", "cloud.rain", "Rain", "Дождь"),
  Track("fire", "flame", "Fire", "Камин"), Track("pages", "book", "Pages", "Страницы"),
  Track("pencil", "pencil", "Pencil", "Карандаш"), Track("clock", "clock", "Clock", "Часы"),
  Track("keys", "pianokeys", "Piano", "Клавиши"), Track("birds", "bird", "Birds", "Птицы"),
  Track("dock", "sailboat", "Mooring", "Причал"),
  Track("night", "moon.stars", "Crickets", "Сверчки"),
]
struct Place {
  let en: String, ru: String, verse: String, line: String, levels: [Double]
  var title: String { tr(en, ru) }
  var subtitle: String { tr(verse, line) }
  init(_ en: String, _ ru: String, _ verse: String, _ line: String, _ mix: [Int]) {
    self.en = en
    self.ru = ru
    self.verse = verse
    self.line = line
    levels = mix.map { Double($0) / 100 }
  }
}
let places = [
  Place(
    "The River", "У реки", "A bell across the water", "Колокол с другого берега",
    [72, 18, 37, 0, 0, 0, 0, 0, 0, 33, 0, 0]),
  Place(
    "The Library", "Библиотека", "One more page before the rain stops",
    "Ещё страница, пока идёт дождь", [0, 0, 0, 63, 29, 71, 0, 22, 0, 0, 0, 0]),
  Place(
    "The Atelier", "Ательер", "Pencil on sunlit paper", "Карандаш на тёплой бумаге",
    [0, 9, 0, 0, 0, 25, 84, 38, 0, 25, 0, 0]),
  Place(
    "The Lighthouse", "Маяк", "Where the evening meets the sea", "Там, где вечер встречает море",
    [70, 52, 36, 0, 0, 0, 0, 0, 0, 0, 25, 0]),
  Place(
    "The Glasshouse", "Оранжерея", "Rain upon the glass", "Капли на стеклянной крыше",
    [10, 15, 0, 47, 0, 0, 0, 0, 26, 41, 0, 0]),
  Place(
    "The Cabin", "У камина", "Snow beyond the firelight", "За окном ложится снег",
    [0, 27, 0, 0, 74, 0, 0, 19, 32, 0, 0, 0]),
  Place(
    "The Observatory", "Обсерватория", "A nocturne for the stars", "Ноктюрн под звёздами",
    [0, 26, 0, 0, 0, 0, 0, 0, 57, 0, 0, 58]),
  Place(
    "The Pier", "Причал", "The boat is home", "Лодка вернулась домой",
    [39, 23, 0, 0, 0, 0, 0, 0, 0, 10, 78, 15]),
]
func validLevels(_ levels: [Double]) -> Bool {
  levels.count == sounds.count && levels.allSatisfy { (0...1).contains($0) }
}
struct Mix: Codable, Equatable, Identifiable {
  let id: UUID, name: String, place: Int, levels: [Double]
  var light: Light?
  var valid: Bool {
    (light?.valid ?? true) && places.indices.contains(place) && validLevels(levels) && !name.isEmpty && name.count <= 48
  }
}
struct Settings: Codable, Equatable {
  var version = 1, scene = 0, levels = places[0].levels, volume = 0.32
  var albums = [Mix]()
  var chosen: UUID?
  var ru: Bool?
  var light: Light?
  var valid: Bool {
    version == 1 && (light?.valid ?? true) && places.indices.contains(scene) && validLevels(levels)
      && (0...1).contains(volume) && albums.allSatisfy { $0.valid }
      && Set(albums.map { $0.id }).count == albums.count
      && (chosen == nil || custom?.place == scene)
  }
  var custom: Mix? { albums.first { $0.id == chosen } }
  var changed: Bool { light != custom?.light || levels != (custom?.levels ?? places[scene].levels) }
  var name: String { custom?.name ?? places[scene].title }
}
enum Problem: Error { case format, unavailable, empty }
struct Library {
  let dir: URL
  var url: URL { dir.appendingPathComponent("collection.json") }
  var fm: FileManager { .default }
  func check() throws {
    guard dir.resolvingSymlinksInPath().path == dir.standardizedFileURL.path,
      url.resolvingSymlinksInPath().path == url.standardizedFileURL.path
    else { throw Problem.unavailable }
  }
  func load() throws -> Settings {
    try check()
    guard fm.fileExists(atPath: url.path) else { return Settings() }
    let a = try fm.attributesOfItem(atPath: url.path)
    guard a[.type] as? FileAttributeType == .typeRegular,
      (a[.size] as? NSNumber)?.intValue ?? Int.max < 4_000_000
    else { throw Problem.format }
    let s = try JSONDecoder().decode(Settings.self, from: Data(contentsOf: url))
    guard s.valid else { throw Problem.format }
    return s
  }
  func write(_ s: Settings) throws {
    try check()
    guard s.valid else { throw Problem.format }
    if !fm.fileExists(atPath: dir.path) {
      try fm.createDirectory(
        at: dir, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    }
    let e = JSONEncoder()
    e.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try e.encode(s)
    guard data.count < 4_000_000 else { throw Problem.format }
    try data.write(to: url, options: .atomic)
  }
}
