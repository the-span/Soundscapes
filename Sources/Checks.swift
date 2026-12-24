import AVFoundation
import AppKit
import SwiftUI

@MainActor func test(_ dest: URL) {
  let fm = FileManager.default
  let tmp = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(
    "Soundscapes-" + UUID().uuidString)
  do {
    try fm.createDirectory(at: tmp, withIntermediateDirectories: false)
    defer { try? fm.removeItem(at: tmp) }
    try fm.createDirectory(at: dest, withIntermediateDirectories: false)
    func check(_ ok: Bool, _ what: String) throws {
      if !ok {
        print("FAIL", what)
        throw Problem.format
      }
    }
    try checkSeasons(dest)
    let library = Library(dir: tmp.appendingPathComponent("records"))
    let m = Player(library, testing: true)
    try check(!m.playing && !fm.fileExists(atPath: library.url.path), "silent launch")
    func snap(_ name: String, _ width: CGFloat = 1060, _ height: CGFloat = 718) throws {
      let renderer = ImageRenderer(content: Studio(m: m).frame(width: width, height: height))
      renderer.scale = 2
      guard let cg = renderer.cgImage,
        let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])
      else { throw Problem.format }
      try data.write(to: dest.appendingPathComponent(name + ".png"))
      // Compare all four corners in the rendered window to the source, including during play.
      let i = m.prefs.scene
      let panel = m.screen == .focus ? 0 : min(max(width * 0.23, 194), 346)
      let area = CGSize(width: width - panel, height: m.screen == .focus ? height : height - 353)
      let size = fittedPainting(i, light: m.prefs.light, in: area)
      let origin = CGPoint(
        x: panel + (area.width - size.width) / 2,
        y: (m.screen == .focus ? 0 : 51) + (area.height - size.height) / 2)
      let shot = NSBitmapImageRep(cgImage: cg)
      let original = NSBitmapImageRep(
        cgImage: painting(i, m.prefs.light).cgImage(
          forProposedRect: nil, context: nil, hints: nil)!)
      func average(_ image: NSBitmapImageRep, _ rect: CGRect, _ x: CGFloat, _ y: CGFloat) -> SIMD3<
        Double
      > {
        var sum = SIMD3<Double>.zero
        for row in 0..<12 {
          for col in 0..<12 {
            let px = rect.minX + rect.width * (x + (CGFloat(col) - 5.5) * 0.003)
            let py = rect.minY + rect.height * (y + (CGFloat(row) - 5.5) * 0.003)
            let c = image.colorAt(x: Int(px), y: Int(py))!.usingColorSpace(.sRGB)!
            sum += SIMD3(Double(c.redComponent), Double(c.greenComponent), Double(c.blueComponent))
          }
        }
        return sum / 144
      }
      let src = CGRect(x: 0, y: 0, width: original.pixelsWide, height: original.pixelsHigh)
      let dst = CGRect(origin: origin, size: size).applying(CGAffineTransform(scaleX: 2, y: 2))
      for x: CGFloat in [0.025, 0.975] {
        for y: CGFloat in [0.04, 0.96] {
          let diff = average(shot, dst, x, y) - average(original, src, x, y)
          try check(
            max(abs(diff.min()), abs(diff.max())) < 0.065,
            name + " edge " + String(describing: diff))
        }
      }
    }
    for s in sounds {
      try check(NSImage(systemSymbolName: s.icon, accessibilityDescription: nil) != nil, s.icon)
    }
    for p in places { try check(validLevels(p.levels), p.title) }
    try check(paintings.allSatisfy { $0.size.width > 300 }, "art")
    for i in paintings.indices {
      for frame in [
        CGSize(width: 1060, height: 365), CGSize(width: 900, height: 580),
        CGSize(width: 1470, height: 956), CGSize(width: 2560, height: 1080),
        CGSize(width: 920, height: 1350),
      ] {
        let fit = fittedPainting(i, in: frame)
        try check(
          fit.width <= frame.width + 0.001 && fit.height <= frame.height + 0.001
            && min(abs(fit.width - frame.width), abs(fit.height - frame.height)) < 0.001
            && abs(fit.width / fit.height - paintingAspect(i)) < 0.00001, "full painting")
      }
    }
    print("PASS 8 complete paintings in 5 frame shapes")
    m.language(true)
    try snap("River")
    m.pick(2)
    try snap("Atelier", 1470, 900)
    m.screen = .focus
    try snap("Focus", 1470, 956)
    m.screen = .player
    m.pick(1)
    try snap("Library", 900, 580)
    m.pick(4)
    try snap("Glasshouse")
    m.pick(5)
    try snap("Cabin")
    m.pick(7)
    try snap("Pier")
    m.language(false)
    m.pick(6)
    try snap("Observatory")
    m.pick(3)
    try snap("Lighthouse")
    m.screen = .player
    m.togglePlay()
    guard let d = m.deck, m.playing else {
      print(m.message)
      throw Problem.unavailable
    }
    try snap("Playing", 1152, 760)
    m.screen = .focus
    try snap("Wide", 1720, 700)
    m.screen = .player
    m.language(true)
    m.pick(0)
    m.season(3)
    m.daylight(3)
    try snap("WinterNight")
    m.pick(2)
    m.season(0)
    m.daylight(0)
    m.screen = .focus
    try snap("SpringAtelier", 1470, 956)
    m.screen = .player
    m.pick(3)
    m.reset()
    m.language(false)
    print("PASS rendered corners, 8 scenes, playback, focus, seasonal art and ultrawide")
    let pcm = AVAudioPCMBuffer(pcmFormat: d.format, frameCapacity: 4096)!
    struct Measure {
      var peak: Float = 0
      var energy = 0.0
      var count = 0
      var rms: Double { sqrt(energy / Double(count)) }
    }
    func render(_ n: Int, _ f: AVAudioFile? = nil) throws -> Measure {
      var res = Measure()
      var frames = n
      var wait = 0
      while frames > 0 {
        let requested = AVAudioFrameCount(min(frames, 4096))
        let state = try d.engine.renderOffline(requested, to: pcm)
        if state == .cannotDoInCurrentContext && wait < 10 {
          wait += 1
          continue
        }
        guard state == .success, pcm.frameLength > 0, let planes = pcm.floatChannelData else {
          throw Problem.empty
        }
        try f?.write(from: pcm)
        for k in 0..<2 {
          for j in 0..<Int(pcm.frameLength) {
            let x = planes[k][j]
            res.peak = max(res.peak, abs(x))
            res.energy += Double(x * x)
          }
        }
        frames -= Int(pcm.frameLength)
        res.count += Int(pcm.frameLength) * 2
      }
      return res
    }
    m.volume(0.13)
    m.mute()
    try check(!m.audible, "mute")
    m.mute()
    try check(m.prefs.volume == 0.13, "return to previous level")
    m.volume(1)
    var settings = d.format.settings
    settings[AVLinearPCMIsNonInterleaved] = false
    let output = try AVAudioFile(
      forWriting: dest.appendingPathComponent("Walk.wav"), settings: settings)
    m.volume(0.70)
    for i in [0, 1, 2, 3, 4, 5, 6, 7] {
      m.pick(i)
      if i == 7 {
        _ = try render(24000 * 7, output)
        d.board.master(0, ramp: 2.4)
        _ = try render(24000 * 3, output)
      } else {
        _ = try render(24000 * 10, output)
      }
    }
    m.volume(1)
    for (i, p) in places.enumerated() {
      m.pick(i)
      _ = try render(24000 * 2)
      let r = try render(24000 * 6)
      print(p.en, String(format: "%.2f dB peak %.3f", 20 * log10(r.rms), r.peak))
      try check(r.rms > 0.001 && r.peak < 0.96, p.en)
    }
    for i in sounds.indices {
      for j in sounds.indices { m.change(j, j == i ? 1 : 0) }
      _ = try render(24000)
      let r = try render(24000 * 30)
      try check(r.rms > 0.0001 && r.peak < 0.96, sounds[i].file)
    }
    for i in 0...3 {
      m.daylight(i)
      try check(m.prefs.valid, "hour")
      m.season(i)
      try check(m.prefs.valid, "season")
    }
    for i in sounds.indices { m.change(i, 1) }
    _ = try render(24000)
    try check(try render(24000 * 12).peak < 0.96, "limiter")
    m.pick(1)
    m.change(0, 0.44)
    m.flip(0)
    m.flip(0)
    try check(m.prefs.levels[0] == 0.44, "mute restore")
    m.name = "After rain"
    m.save()
    let reopened = try library.load()
    try check(reopened == m.prefs && reopened.albums.count == 1, "save")
    m.screen = .sleeves
    let a = reopened.albums[0]
    m.pick(0)
    m.pick(a.place, album: a)
    try check(m.prefs.name == "After rain" && !m.prefs.changed, "reopen")
    m.removeAlbum(a)
    try check(try library.load().albums.isEmpty, "remove")
    let now = Date()
    m.timer(5, now: now)
    m.tick(now.addingTimeInterval(295))
    try check(m.fade == 0.5, "fade")
    m.tick(now.addingTimeInterval(300))
    try check(!m.playing && m.ending == nil, "timer")
    m.pending?.cancel()
    let damaged = Data("invalid".utf8)
    try damaged.write(to: library.url)
    let safe = Player(library, testing: true)
    safe.persist()
    let bytes = try Data(contentsOf: library.url)
    try check(!safe.writable && bytes == damaged, "preserve")
    print(
      "PASS 8 scenes, 12 tracks, 4 sound palettes, 4 seasons, mute, limiter, timer, shelf, damaged file"
    )
  } catch {
    print("Error:", error)
    exit(1)
  }
}

// Real window, real audio engine, isolated settings and zero samples sent to output.
@MainActor func windowChecks() {
  func finish(_ message: String, ok: Bool = false) {
    print(message)
    model.clock?.invalidate()
    model.pending?.cancel()
    model.pending = nil
    model.deck?.engine.stop()
    try? FileManager.default.removeItem(at: testDirectory)
    if !ok { exit(1) }
    window.close()
  }
  func key(_ n: UInt16, _ chars: String, _ flags: NSEvent.ModifierFlags = []) {
    let k = NSEvent.keyEvent(
      with: .keyDown, location: .zero, modifierFlags: flags,
      timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
      context: nil, characters: chars, charactersIgnoringModifiers: chars, isARepeat: false,
      keyCode: n)!
    NSApp.sendEvent(k)
  }
  guard window.isVisible && model.library.dir == testDirectory && !model.playing else {
    return finish("FAIL launch")
  }
  key(124, "\u{f703}")
  guard model.prefs.scene == 1 else { return finish("FAIL next place") }
  key(49, " ")
  guard model.playing, let deck = model.deck else { return finish("FAIL audio") }
  key(37, "l", .command)
  guard model.screen == .sleeves else { return finish("FAIL shelf") }
  DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
    guard boardFrame(deck.board.ptr) > 0 && deck.engine.mainMixerNode.outputVolume == 0 else {
      return finish("FAIL silent hardware path")
    }
    key(53, "\u{1b}")
    key(34, "i", .command)
    guard model.screen == .focus else { return finish("FAIL focus") }
    key(38, "j", .command)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
      guard window.attachedSheet != nil, model.dialog == .ambience else {
        return finish("FAIL seasons")
      }
      model.season(3)
      model.daylight(3)
      guard model.prefs.light == Light(season: 3, hour: 3), model.playing else {
        return finish("FAIL live light")
      }
      model.dialog = nil
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
        key(53, "\u{1b}")
        key(49, " ")
        key(1, "s", .command)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
          guard
            !model.playing && model.screen == .player && model.dialog == .save
              && window.attachedSheet != nil
          else { return finish("FAIL sheet") }
          model.name = "Window test"
          model.save()
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard
              window.attachedSheet == nil
                && (try? model.library.load().albums.first?.name) == "Window test"
            else { return finish("FAIL save") }
            finish(
              "PASS window, arrows, space, shelf, focus, seasons, sheet, save and muted audio output",
              ok: true)
          }
        }
      }
    }
  }
}
