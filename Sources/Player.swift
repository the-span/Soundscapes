import AVFoundation
import AppKit
import SwiftUI

enum Screen { case player, sleeves, focus }
enum Dialog: Identifiable {
  case save, timer, about, language, ambience
  var id: Self { self }
}
final class Player: NSObject, ObservableObject, NSWindowDelegate, NSApplicationDelegate {
  let library: Library
  let testing: Bool
  var deck: Deck?
  @Published var prefs = Settings()
  @Published var screen = Screen.player
  @Published var dialog: Dialog?
  @Published var message = ""
  @Published var name = ""
  @Published var remain = 0
  @Published var playing = false
  @Published var warning = ""
  var ending: Date?
  var writable = true
  var restore = Array(repeating: 0.5, count: sounds.count)
  var pending: DispatchWorkItem?
  var clock: Timer?
  var stamp = Date()
  var phase = 0.0
  var place: Place { places[prefs.scene] }
  var seconds: String { String(format: "%d:%02d", remain / 60, remain % 60) }
  var headline: String { prefs.name + (prefs.changed ? "  ·" : "") }
  var audible: Bool { prefs.volume > 0 && prefs.levels.contains { $0 > 0 } }
  init(_ lib: Library, testing: Bool = false) {
    library = lib
    self.testing = testing
    super.init()
    do { prefs = try lib.load() } catch {
      writable = false
      warning = tr(
        "Library unreadable. Original kept. Changes are temporary.",
        "Полка не читается. Файл сохранён. Изменения временные.")
    }
    if let r = prefs.ru { russian = r }
  }
  func language(_ ru: Bool) {
    russian = ru
    if !testing { setupMenus() }
    prefs.ru = ru
    message = ""
    dialog = nil
    persist()
  }
  func persist() {
    guard writable else { return }
    do {
      try library.write(prefs)
      warning = ""
    } catch { warning = tr("Could not save your library.", "Не удалось записать изменения.") }
  }
  func deferWrite() {
    pending?.cancel()
    let work = DispatchWorkItem { [weak self] in self?.persist() }
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
  }
  func messageFor(_ text: String) {
    message = text
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
      if self?.message == text { self?.message = "" }
    }
  }
  func mix(_ ramp: Float = 0.21) {
    if playing { deck?.board.set(prefs.levels, ramp: ramp) }
    deferWrite()
  }
  func pick(_ i: Int, album: Mix? = nil) {
    guard places.indices.contains(i), album == nil || album?.place == i else { return }
    var next = prefs
    next.scene = i
    next.chosen = album?.id
    next.levels = album?.levels ?? places[i].levels
    if let album {
      next.light = album.light
    } else if let light = next.light {
      apply(light, to: &next.levels, at: i)
    }
    prefs = next
    for (j, v) in prefs.levels.enumerated() { restore[j] = v > 0 ? v : 0.54 }
    if screen == .sleeves { screen = .player }
    message = ""
    mix(1.95)
  }
  func step(_ delta: Int) { pick((prefs.scene + places.count + delta) % places.count) }
  func removeAlbum(_ a: Mix) {
    guard writable, prefs.albums.contains(where: { $0.id == a.id }) else { return }
    var next = prefs
    next.albums.removeAll { $0.id == a.id }
    if next.chosen == a.id { next.chosen = nil }
    do {
      try library.write(next)
      prefs = next
    } catch {
      warning = tr(
        "Record kept. Unable to update.", "Не удалось обновить полку. Пластинка сохранена.")
    }
  }
  func beginSave() {
    name = prefs.custom?.name ?? ""
    message = ""
    dialog = .save
  }
  func save() {
    let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard writable, !n.isEmpty, n.count <= 48, !n.contains("\n"),
      prefs.levels.contains(where: { $0 > 0 })
    else { return }
    let a = Mix(id: UUID(), name: n, place: prefs.scene, levels: prefs.levels, light: prefs.light)
    var next = prefs
    next.albums.insert(a, at: 0)
    next.chosen = a.id
    do {
      try library.write(next)
      prefs = next
      dialog = nil
      messageFor(tr("Record saved", "Пластинка сохранена"))
    } catch { warning = tr("Could not save record.", "Не удалось сохранить пластинку.") }
  }
  func change(_ i: Int, _ v: Double) {
    if prefs.levels[i] > 0 { restore[i] = prefs.levels[i] }
    prefs.levels[i] = min(1, max(0, v))
    mix(0.085)
  }
  func flip(_ i: Int) { change(i, prefs.levels[i] > 0 ? 0 : max(0.1, restore[i])) }
  func reset() {
    if prefs.custom == nil { prefs.light = nil }
    pick(prefs.scene, album: prefs.custom)
  }
  private var lastVolume = 0.32
  func mute() {
    if prefs.volume > 0 {
      lastVolume = prefs.volume
      volume(0)
    } else {
      volume(lastVolume)
    }
  }
  func volume(_ value: Double) {
    prefs.volume = min(1, max(0, value))
    if playing { deck?.board.master(prefs.volume * fade, ramp: 0.082) }
    deferWrite()
  }
  var fade: Double { ending == nil ? 1 : min(1, Double(remain) / 10) }
  func timer(_ minutes: Int, now: Date = Date()) {
    remain = max(0, minutes * 60)
    ending = minutes > 0 ? now.addingTimeInterval(Double(remain)) : nil
    if playing { deck?.board.master(prefs.volume * fade, ramp: 0.5) }
  }
  func tick(_ now: Date = Date()) {
    if let end = ending {
      let n = max(0, Int(ceil(end.timeIntervalSince(now))))
      if n != remain { remain = n }
      if n == 0 {
        ending = nil
        pause()
        messageFor(tr("Sleep timer ended", "Таймер завершён"))
        return
      }
      if n <= 10 && playing { deck?.board.master(prefs.volume * fade, ramp: 1.55) }
    }
    if playing && deck?.engine.isRunning != true {
      pause()
      messageFor(tr("Output changed. Press Play.", "Аудиовыход изменился. Нажми ▶."))
    }
  }
  func togglePlay() {
    if playing {
      pause()
      return
    }
    if !audible {
      messageFor(
        tr("Turn up a track and the main volume.", "Подними общую громкость и включи одну дорожку.")
      )
      return
    }
    if let end = ending, end <= Date() { timer(0) }
    do {
      if deck == nil { deck = try Deck(offline: testing, muted: windowTest) }
      guard let d = deck else { throw Problem.unavailable }
      d.board.set(prefs.levels, ramp: 0.35)
      d.board.master(prefs.volume * fade, ramp: 0.72)
      try d.start()
      stamp = Date()
      playing = true
    } catch {
      deck = nil
      messageFor(tr("Check the output and audio files.", "Проверь аудиовыход и файлы Фонотеки."))
    }
  }
  func pause() {
    guard playing else { return }
    phase = rotation(Date())
    playing = false
    deck?.board.master(0, ramp: 0.045)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
      if let self, !self.playing { self.deck?.engine.pause() }
    }
  }
  func rotation(_ d: Date) -> Double {
    (phase + (playing ? d.timeIntervalSince(stamp) * 0.12 : 0)).truncatingRemainder(dividingBy: 1)
  }
  func startEvents() {
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(sleeping), name: NSWorkspace.willSleepNotification, object: nil)
    clock = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
      self?.tick()
    }
  }
  @objc func sleeping() { pause() }
  func windowWillClose(_ n: Notification) { NSApp.terminate(nil) }
  func applicationWillTerminate(_ n: Notification) {
    deck?.engine.stop()
    pending?.cancel()
    if pending != nil { persist() }
    clock?.invalidate()
  }
}

extension Player {
  // Combine season and hour once. The result is independent of tap order, and
  // a new setting never overwrites unrelated manual track adjustments.
  private func apply(
    _ light: Light, to levels: inout [Double], at scene: Int, from old: Light? = nil
  ) {
    let t = light.hour
    let s = light.season
    if t != old?.hour {
      levels[2] = [0.25, 0, 0.24, 0][t]
      if scene != 5 { levels[4] = [0.12, 0, 0.40, 0.10][t] }
      levels[8] = [0.08, 0, 0.30, 0.18][t]
    }
    if s != old?.season {
      levels[1] = [0.18, 0.12, 0.34, 0.41][s]
      levels[3] = [0.44, 0, 0.56, 0][s]
    }
    if scene == 5 {
      levels[4] = t == 1 && s == 0 ? 0 : [0.42, 0.29, 0.62, 0.74][s]
    }
    levels[9] = [0.58, 0.35, 0.14, 0][t] * [1.0, 0.82, 0.30, 0.14][s]
    levels[11] = [0.0, 0.03, 0.24, 0.58][t] * [0.22, 1.0, 0.24, 0.0][s]
  }
  private func paint(_ light: Light?) {
    guard light != prefs.light, light?.valid ?? true else { return }
    var next = prefs
    if let light {
      apply(light, to: &next.levels, at: next.scene, from: prefs.light)
    } else {
      for track in [1, 2, 3, 4, 8, 9, 11] { next.levels[track] = place.levels[track] }
    }
    next.light = light
    prefs = next
    mix(1.2)
  }
  func daylight(_ index: Int) {
    let base = prefs.light ?? Light.original(prefs.scene)
    paint(Light(season: base.season, hour: index))
  }
  func season(_ index: Int) {
    let base = prefs.light ?? Light.original(prefs.scene)
    paint(Light(season: index, hour: base.hour))
  }
  func originalArt() { paint(nil) }
}
