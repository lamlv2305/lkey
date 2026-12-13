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
        menu.addItem(withTitle: "About LKey", action: #selector(showAbout), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit LKey", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu

        let defaults = UserDefaults.standard
        keyboard = KeyboardTap(
            toggleKeyCode: defaults.integer(forKey: Settings.toggleKeyCode),
            toggleModifiers: UInt64(defaults.integer(forKey: Settings.toggleModifiers))
        ) { [weak self] in self?.toggle() }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.keyboard?.reset() }
        }
        update()
    }

    @objc func toggle() {
        vietnamese.toggle()
    }

    @objc func showAbout() {
        let credits = NSMutableAttributedString(
            string: "Vietnamese Telex input for macOS.\nInspired by NAKL (Huy Phan)\nand xvnkb (Dao Hai Lam).\n",
            attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)]
        )
        credits.append(NSAttributedString(string: "github.com/lamlv2305/lkey", attributes: [
            .link: URL(string: "https://github.com/lamlv2305/lkey")!,
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
        ]))
        credits.setAlignment(.center, range: NSRange(location: 0, length: credits.length))
        // A menu bar app is never frontmost on its own, so the panel would open behind other windows.
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    private func update() {
        keyboard?.enabled = vietnamese
        item.button?.title = vietnamese ? "V" : "E"
        modeItem.title = vietnamese ? "Switch to English" : "Switch to Telex"
    }
}
