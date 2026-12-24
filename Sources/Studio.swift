import AppKit
import SwiftUI

func smallCaps(_ s: String) -> some View {
  Text(s.uppercased()).tracking(2.1).font(.system(size: 10, weight: .semibold)).foregroundStyle(
    ochre)
}
private typealias ViewState<Value> = SwiftUI.State<Value>
struct Studio: View {
  @ObservedObject var m: Player
  @ViewState private var removing: Mix?
  @ViewState private var hideControls = false
  @ViewState private var dismissJob: DispatchWorkItem?
  @Environment(\.accessibilityReduceMotion) var reduce
  var body: some View {
    GeometryReader { g in
      ZStack {
        paper.ignoresSafeArea()
        if m.screen == .focus {
          focus
        } else {
          VStack(spacing: 0) {
            header.frame(height: 50)
            Rectangle().fill(rule).frame(height: 1)
            if m.screen == .sleeves {
              shelf
            } else {
              hero.frame(height: max(214, g.size.height - 353))
              transport.frame(height: 82)
              Rectangle().fill(rule).frame(height: 1)
              mixer.frame(height: 183)
              status.frame(height: 36)
            }
          }
        }
      }
    }.frame(minWidth: 900, minHeight: 580).foregroundStyle(ink)
      .buttonStyle(.plain).environment(\.colorScheme, .light)
      .sheet(item: $m.dialog) { dialog in
        DialogBox(m: m, dialog: dialog).environment(\.colorScheme, .light)
      }
      .alert(
        tr("Remove this record?", "Убрать пластинку с полки?"),
        isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
        presenting: removing
      ) { mix in
        Button(tr("Remove", "Убрать"), role: .destructive) { m.removeAlbum(mix) }
        Button(tr("Cancel", "Отмена"), role: .cancel) {}
      } message: { mix in
        Text(mix.name)
      }
  }
  var header: some View {
    HStack(spacing: 20) {
      Wordmark()
      Spacer()
      Button {
        m.screen = m.screen == .sleeves ? .player : .sleeves
      } label: {
        Label(
          m.screen == .sleeves ? tr("Player", "Проигрыватель") : tr("Records", "Пластинки"),
          systemImage: m.screen == .sleeves ? "play.circle" : "rectangle.stack")
      }.keyboardShortcut("l", modifiers: .command)
      Button {
        m.dialog = .timer
      } label: {
        Label(m.remain > 0 ? m.seconds : tr("Timer", "Таймер"), systemImage: "timer")
      }.keyboardShortcut("t", modifiers: .command).disabled(m.remain == 0 && !m.playing)
      Button {
        m.screen = .focus
      } label: {
        Label(tr("Immerse", "Созерцать"), systemImage: "viewfinder")
      }.keyboardShortcut("i", modifiers: .command)
      Rectangle().fill(rule).frame(width: 1, height: 15)
      Button {
        m.dialog = .language
      } label: {
        Text(russian ? "RU" : "EN").font(.system(size: 11, weight: .bold))
      }.help("English · Русский")
      Button {
        m.dialog = .about
      } label: {
        Image(systemName: "questionmark.circle").font(.system(size: 15))
      }.help(tr("About and shortcuts", "О программе и клавишах"))
    }.font(.system(size: 13, weight: .medium)).padding(.horizontal, 29)
  }
  var art: some View {
    let light = m.prefs.light
    let key = [m.prefs.scene, light?.hour ?? -1, light?.season ?? -1]
    return ZStack {
      Landscape(index: m.prefs.scene, light: light).id(key).transition(.opacity)
    }.animation(reduce ? nil : .easeInOut(duration: 0.6), value: key)
  }
  var hero: some View {
    GeometryReader { g in
      let index = m.prefs.scene
      let panel = min(max(g.size.width * 0.23, 194), 346)
      let canvas = fittedPainting(index, light: m.prefs.light, in: CGSize(
        width: g.size.width - panel, height: g.size.height))
      let size = min(g.size.height - 60, panel * 0.81, 265)
      HStack(spacing: 0) {
        VStack(spacing: 14) {
          Button(action: m.togglePlay) {
            Vinyl(m: m).frame(width: size, height: size).contentShape(Circle())
          }.accessibilityLabel(playLabel).help(playLabel)
          HStack(spacing: 4) {
            ForEach(0..<8, id: \.self) { i in
              Button { m.pick(i) } label: {
                Capsule().fill(i == index ? ink : ink.opacity(0.35))
                  .frame(width: i == index ? 21 : 6, height: 6)
                  .frame(minWidth: 13, minHeight: 21).contentShape(Rectangle())
              }.help(places[i].title).accessibilityLabel(places[i].title)
            }
          }
        }.frame(width: panel)
        Button { m.screen = .focus } label: {
          art.frame(width: canvas.width, height: canvas.height).contentShape(Rectangle())
        }.help(tr("Immerse", "Созерцать") + "  ·  ⌘I")
          .accessibilityLabel(tr("Immerse", "Созерцать"))
          .shadow(color: ink.opacity(0.15), radius: 8, y: 3)
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
          Image(nsImage: painting(index, m.prefs.light)).resizable().scaledToFill()
            .blur(radius: 55, opaque: true).opacity(0.29)
            .frame(width: g.size.width, height: g.size.height).clipped()
        }
    }
  }
  var playLabel: String { m.playing ? tr("Pause", "Пауза") : tr("Play", "Слушать") }
  var buttons: some View {
    HStack(spacing: 16) {
      Button {
        m.step(-1)
      } label: {
        Image(systemName: "backward.end.fill").font(.system(size: 17)).frame(width: 24, height: 34)
      }.help(tr("Previous", "Назад"))
      Button(action: m.togglePlay) {
        Image(systemName: m.playing ? "pause.fill" : "play.fill").font(.system(size: 18)).offset(
          x: m.playing ? 0 : 1
        ).frame(width: 48, height: 48).foregroundStyle(paper).background(ink, in: Circle())
      }.help(playLabel + "  ·  Space").accessibilityLabel(playLabel)
      Button {
        m.step(1)
      } label: {
        Image(systemName: "forward.end.fill").font(.system(size: 17)).frame(width: 24, height: 34)
      }.help(tr("Next", "Вперёд"))
    }
  }
  var transport: some View {
    HStack(spacing: 21) {
      buttons
      Rectangle().fill(rule).frame(width: 1, height: 38)
      Button {
        m.screen = .sleeves
      } label: {
        VStack(alignment: .leading, spacing: 2) {
          HStack {
            Text(m.headline).font(.custom("Georgia", size: 26)).lineLimit(1).truncationMode(.middle)
            Image(systemName: "chevron.down").font(.caption)
          }
          Text(m.prefs.light?.caption(m.prefs.scene) ?? m.place.subtitle).font(.custom("Georgia-Italic", size: 13)).foregroundStyle(
            ink.opacity(0.8)
          ).lineLimit(1)
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
      HStack(spacing: 7) {
        Button {
          m.mute()
        } label: {
          Image(systemName: m.prefs.volume > 0 ? "speaker.wave.2.fill" : "speaker.slash.fill")
            .frame(width: 20)
        }.help(tr("Mute / unmute", "Выключить или вернуть звук"))
        Level(label: tr("Volume", "Громкость"), value: m.prefs.volume, update: m.volume).frame(
          width: 105)
        Text("\(Int((m.prefs.volume*100).rounded()))%").font(.caption.monospacedDigit()).frame(
          width: 36)
      }
      Button(action: m.beginSave) {
        Label(tr("Save mix", "Сохранить"), systemImage: "plus.circle").font(
          .system(size: 13, weight: .medium)
        ).padding(.horizontal, 16).frame(height: 34).overlay(Capsule().stroke(ink.opacity(0.6)))
      }.keyboardShortcut("s", modifiers: .command).disabled(!m.writable)
    }.padding(.horizontal, 32)
  }
  var mixer: some View {
    VStack(spacing: 0) {
      HStack(spacing: 18) {
        smallCaps(tr("Sound layers", "Звуки места"))
        Spacer()
        Button {
          m.dialog = .ambience
        } label: {
          Label(m.prefs.light?.title ?? tr("Time & season", "Время и сезон"), systemImage: "leaf")
        }.help(tr("Time & season", "Время и сезон") + "  ·  ⌘J")
        Button(action: m.reset) {
          Label(tr("Reset", "Вернуть исходное"), systemImage: "arrow.counterclockwise")
        }.disabled(!m.prefs.changed)
      }.font(.system(size: 12)).foregroundStyle(ochre).frame(height: 39)
      HStack(spacing: 38) {
        ForEach(0..<3, id: \.self) { col in
          VStack(spacing: 6) {
            ForEach(0..<4, id: \.self) { row in channel(col * 4 + row) }
          }
        }
      }
    }.padding(.horizontal, 32)
  }
  func channel(_ i: Int) -> some View {
    let sound = sounds[i]
    let level = m.prefs.levels[i]
    return HStack(spacing: 7) {
      Button {
        m.flip(i)
      } label: {
        HStack(spacing: 8) {
          Image(systemName: sound.icon).font(.system(size: 13)).frame(width: 26, height: 26)
            .background(level > 0 ? tide.opacity(0.11) : ink.opacity(0.04), in: Circle())
          Text(sound.name).font(.system(size: 13, weight: level > 0 ? .medium : .regular))
        }.frame(width: 108, alignment: .leading).contentShape(Rectangle())
      }.foregroundStyle(level > 0 ? tide : ink.opacity(0.75)).help(
        tr("Toggle ", "Вкл. или выкл. · ") + sound.name)
      Level(label: sound.name, value: level) { m.change(i, $0) }
      Text(String(Int((level * 100).rounded()))).font(.system(size: 11, design: .monospaced)).frame(
        width: 21, alignment: .trailing
      ).foregroundStyle(level > 0 ? tide : ink.opacity(0.6))
    }
  }
  var status: some View {
    HStack {
      if !m.warning.isEmpty {
        Text(m.warning).foregroundStyle(ochre)
      } else if !m.message.isEmpty {
        Text(m.message)
      } else {
        Text(
          tr(
            "Space   Play or pause      ←   →   Change place",
            "Пробел   Звук и пауза       ←   →   Сменить место"))
      }
      Spacer()
      Text("SOUNDSCAPES    /    VOL. 01").font(.system(size: 10, weight: .medium)).tracking(1.7)
    }.font(.system(size: 11)).foregroundStyle(ink.opacity(0.8)).padding(.horizontal, 32).frame(
      maxHeight: .infinity
    ).background(ink.opacity(0.036))
  }
  var shelf: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        smallCaps(tr("The collection   /   Eight places", "Коллекция   /   Восемь мест"))
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 22), count: 4), spacing: 22
        ) {
          ForEach(0..<8, id: \.self) { i in
            Button {
              m.pick(i)
            } label: {
              VStack(alignment: .leading, spacing: 9) {
                Landscape(index: i, light: m.prefs.light).aspectRatio(paintingAspect(i, m.prefs.light), contentMode: .fit)
                HStack {
                  smallCaps(numbers[i])
                  Text(places[i].title).font(.custom("Georgia", size: 18))
                  Spacer()
                  if i == m.prefs.scene { Image(systemName: "waveform").foregroundStyle(tide) }
                }
              }
            }
          }
        }
        Divider()
        smallCaps(tr("Your records", "Твои пластинки"))
        if m.prefs.albums.isEmpty {
          Text(
            tr(
              "Adjust the sound and press ⌘S to keep your mix.",
              "Настрой звук и нажми ⌘S, чтобы сохранить свою пластинку.")
          ).font(.custom("Georgia-Italic", size: 14))
        }
        ForEach(m.prefs.albums) { a in
          HStack {
            Button {
              m.pick(a.place, album: a)
            } label: {
              HStack {
                Landscape(index: a.place, light: a.light).frame(width: 62, height: 35)
                Text(a.name).lineLimit(1)
                Spacer()
                Text([places[a.place].title, a.light?.title].compactMap { $0 }.joined(separator: "  ·  ")).foregroundStyle(tide)
              }.contentShape(Rectangle())
            }
            Button {
              removing = a
            } label: {
              Image(systemName: "trash").padding(8)
            }.disabled(!m.writable).help(tr("Remove", "Убрать"))
          }
        }
      }.padding(.horizontal, 32).padding(.vertical, 24)
    }
  }
  func showControls() {
    hideControls = false
    dismissJob?.cancel()
    let job = DispatchWorkItem {
      withAnimation(reduce ? nil : .easeOut(duration: 0.6)) { hideControls = true }
    }
    dismissJob = job
    DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: job)
  }
  var focus: some View {
    ZStack {
      Color(red: 0.06, green: 0.088, blue: 0.115).ignoresSafeArea()
      art.contentShape(Rectangle()).onTapGesture { showControls() }
      if !hideControls {
        VStack {
          Spacer()
          HStack(spacing: 24) {
            buttons
            Text(m.headline).lineLimit(1).font(.custom("Georgia", size: 18)).frame(maxWidth: 200)
            Button { m.dialog = .ambience } label: {
              Image(systemName: "leaf").frame(width: 23, height: 23)
            }.help(tr("Time & season", "Время и сезон") + "  ·  ⌘J")
              .accessibilityLabel(tr("Time & season", "Время и сезон"))
            Button {
              m.screen = .player
            } label: {
              Label(tr("Return", "Назад"), systemImage: "arrow.down.right.and.arrow.up.left")
            }
          }.padding(12).padding(.horizontal, 12).background(paper.opacity(0.93), in: Capsule())
            .padding(26)
        }
      }
    }.onAppear { showControls() }.onContinuousHover { phase in
      if case .active = phase { showControls() }
    }.onDisappear {
      dismissJob?.cancel()
      hideControls = false
    }
  }
}
