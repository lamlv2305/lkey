import AppKit

@MainActor
final class StatusController: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let modeItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
    private var keyboard: KeyboardTap?

    var vietnamese: Bool {
        get { UserDefaults.standard.bool(forKey: Settings.vietnamese) }
        set {
            UserDefaults.standard.set(newValue, forKey: Settings.vietnamese)
            update()
        }
    }

    override init() {
        super.init()
        modeItem.target = self
        let menu = NSMenu()
        menu.addItem(modeItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit LKey", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu

        let defaults = UserDefaults.standard
        keyboard = KeyboardTap(
            toggleKeyCode: defaults.integer(forKey: Settings.toggleKeyCode),
            toggleModifiers: UInt64(defaults.integer(forKey: Settings.toggleModifiers))
        ) { [weak self] in self?.toggle() }
        update()
    }

    @objc func toggle() {
        vietnamese.toggle()
    }

    private func update() {
        item.button?.title = vietnamese ? "V" : "E"
        modeItem.title = vietnamese ? "Switch to English" : "Switch to Telex"
    }
}
