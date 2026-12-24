import AppKit
import SwiftUI

let app = NSApplication.shared
let windowTest = CommandLine.arguments == [CommandLine.arguments[0], "--window-test"]
let testDirectory = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
  .appendingPathComponent("Soundscapes-window-" + UUID().uuidString)
if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--proof" {
  MainActor.assumeIsolated { test(URL(fileURLWithPath: CommandLine.arguments[2])) }
  exit(0)
}
let library = Library(
  dir: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("The Span Commons Soundscapes"))
let model = Player(windowTest ? Library(dir: testDirectory) : library)
let window = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 1060, height: 718),
  styleMask: [.titled, .resizable, .miniaturizable, .closable], backing: .buffered, defer: false)
window.title = "Soundscapes"
window.isReleasedWhenClosed = false
window.titlebarAppearsTransparent = true
window.titlebarSeparatorStyle = .none
window.appearance = NSAppearance(named: .aqua)
window.backgroundColor = NSColor(paper)
let view = NSHostingView(rootView: Studio(m: model))
view.sizingOptions = [.minSize]
window.contentView = view
window.contentMinSize = NSSize(width: 900, height: 580)
window.delegate = model
window.center()
app.delegate = model
app.setActivationPolicy(.regular)
func setupMenus() {
  let menu = NSMenu()
  func section(_ title: String) -> NSMenu {
    let sub = NSMenu(title: title)
    let item = NSMenuItem()
    menu.addItem(item)
    item.submenu = sub
    return sub
  }
  let base = section("Soundscapes")
  base.addItem(
    withTitle: tr("Hide", "Скрыть") + " Soundscapes", action: #selector(NSApplication.hide(_:)),
    keyEquivalent: "h")
  base.addItem(
    withTitle: tr("Quit", "Завершить") + " Soundscapes",
    action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
  let edit = section(tr("Edit", "Правка"))
  for (t, s, k) in [
    (tr("Undo", "Отменить"), "undo:", "z"), (tr("Cut", "Вырезать"), "cut:", "x"),
    (tr("Copy", "Скопировать"), "copy:", "c"), (tr("Paste", "Вставить"), "paste:", "v"),
    (tr("Select All", "Выбрать всё"), "selectAll:", "a"),
  ] { edit.addItem(withTitle: t, action: Selector(s), keyEquivalent: k) }
  let win = section(tr("Window", "Окно"))
  win.addItem(
    withTitle: tr("Close", "Закрыть"), action: #selector(NSWindow.performClose(_:)),
    keyEquivalent: "w")
  win.addItem(
    withTitle: tr("Minimize", "Свернуть"), action: #selector(NSWindow.performMiniaturize(_:)),
    keyEquivalent: "m")
  let full = win.addItem(
    withTitle: tr("Full Screen", "Полный экран"), action: #selector(NSWindow.toggleFullScreen(_:)),
    keyEquivalent: "f")
  full.keyEquivalentModifierMask = [.control, .command]
  app.mainMenu = menu
}
setupMenus()
let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
  guard app.keyWindow === window, window.attachedSheet == nil, model.dialog == nil,
    !(window.firstResponder is NSTextView)
  else { return event }
  if event.modifierFlags.intersection([.command, .option, .control]).isEmpty {
    switch event.keyCode {
    case 49:
      if !event.isARepeat { model.togglePlay() }
      return nil
    case 123:
      model.step(-1)
      return nil
    case 124:
      model.step(1)
      return nil
    case 53:
      model.screen = .player
      return nil
    default: break
    }
  }
  if event.modifierFlags.intersection([.command, .option, .control, .shift]) == .command {
    switch event.keyCode {
    case 34: model.screen = model.screen == .focus ? .player : .focus
    case 38: model.dialog = .ambience
    case 37: model.screen = model.screen == .sleeves ? .player : .sleeves
    case 1: if model.writable { model.beginSave() }
    case 17: if model.playing || model.remain > 0 { model.dialog = .timer }
    default: return event
    }
    return nil
  }
  return event
}
model.startEvents()
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
if windowTest {
  DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { windowChecks() }
}
app.run()
