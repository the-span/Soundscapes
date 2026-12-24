import SwiftUI

struct DialogBox: View {
  @ObservedObject var m: Player
  let dialog: Dialog
  @FocusState private var edit: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Wordmark()
      switch dialog {
      case .save:
        Text(tr("A record of your own", "Своя пластинка")).font(.custom("Georgia", size: 24))
        TextField(tr("Record title", "Название пластинки"), text: $m.name).textFieldStyle(
          .roundedBorder
        ).focused($edit).onAppear { edit = true }
        Text(
          m.warning.isEmpty
            ? tr("Save a new copy · up to 48 characters", "Новая пластинка · до 48 знаков")
            : m.warning
        ).font(.caption)
        if !m.prefs.levels.contains(where: { $0 > 0 }) {
          Text(tr("Turn on a track first.", "Сначала включи хотя бы одну дорожку."))
        }
      case .ambience:
        SeasonPicker(m: m)
      case .timer:
        Text(tr("Sleep timer", "Таймер сна")).font(.custom("Georgia", size: 24))
        Text(
          tr(
            "The last ten seconds fade to silence.",
            "За последние десять секунд звук плавно стихнет."))
        HStack {
          ForEach([5, 15, 30, 45, 60, 90], id: \.self) { n in
            Button("\(n) " + tr("min", "мин")) {
              m.timer(n)
              m.dialog = nil
            }
          }
        }
        if m.remain > 0 {
          Button(tr("Cancel timer", "Отключить таймер")) {
            m.timer(0)
            m.dialog = nil
          }
        }
      case .language:
        Text("Language   /   Язык").font(.custom("Georgia", size: 24))
        HStack {
          Button("Русский") { m.language(true) }
          Button("English") { m.language(false) }
        }
      case .about:
        Text("Soundscapes   ·   1.1.0").font(.custom("Georgia", size: 26))
        Text(
          tr(
            "Eight places. Twelve sounds. Make a place to listen.",
            "Восемь мест и двенадцать звуков. Собери своё место у воды."))
        Text(
          tr(
            "Space    Play or pause\n←  →       Change place\n⌘L         Record shelf\n⌘S         Save a mix\n⌘T         Sleep timer while playing\n⌘I          Immerse · Esc to return\n⌃⌘F       Full screen",
            "Пробел    Слушать или поставить на паузу\n←  →          Сменить место\n⌘L            Полка с пластинками\n⌘S            Сохранить сочетание\n⌘T            Таймер во время воспроизведения\n⌘I             Созерцание · Esc для выхода\n⌃⌘F          Полный экран"
          )
        ).lineSpacing(5)
        Text(
          tr(
            "Click a track name to mute or restore it. ⌘J changes light and season in both art and sound. Your mixes stay on this Mac.",
            "Нажми название дорожки, чтобы выключить или вернуть её. ⌘J меняет время и сезон в акварели и звуке. Пластинки хранятся на этом Маке."
          ))
        Button(tr("Open license", "Открыть лицензию")) {
          NSWorkspace.shared.open(assets.appendingPathComponent("LICENSE.txt"))
        }
      }
      HStack {
        if dialog == .ambience {
          Button(tr("Original", "Оригинал")) { m.originalArt() }
            .disabled(m.prefs.light == nil)
          Text(tr("Then ⌘S to save", "После «Готово» — ⌘S"))
            .font(.caption).foregroundStyle(ink.opacity(0.75))
        }
        Spacer()
        Button(
          dialog == .save
            ? tr("Cancel", "Отмена")
            : (dialog == .ambience ? tr("Done", "Готово") : tr("Close", "Закрыть"))
        ) { m.dialog = nil }
        .keyboardShortcut(.cancelAction)
        if dialog == .save {
          Button(tr("Save", "Сохранить")) { m.save() }.keyboardShortcut(.defaultAction)
            .disabled(
              m.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || m.name.count > 48
                || !m.prefs.levels.contains { $0 > 0 })
        }
      }
    }.frame(width: 450, alignment: .leading).fixedSize(horizontal: false, vertical: true).padding(
      29
    ).foregroundStyle(ink).background(paper).buttonStyle(.bordered).tint(tide)
  }
}
