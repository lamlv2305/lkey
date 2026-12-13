import AppKit
import ServiceManagement
import Sparkle

@MainActor
final class StatusController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let modeItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Open at Login", action: #selector(toggleOpenAtLogin), keyEquivalent: "")
    private let updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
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
        loginItem.target = self
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(modeItem)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(withTitle: "Check for Updates…", action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
                     keyEquivalent: "").target = updater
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
        ) { [weak self] note in
            let bundleID = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
            MainActor.assumeIsolated { self?.keyboard?.appChanged(bundleID) }
        }
        keyboard?.appChanged(NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
        update()
    }

    @objc func toggle() {
        vietnamese.toggle()
    }

    // The user can also change this in System Settings, so read it each time the menu opens.
    func menuWillOpen(_ menu: NSMenu) {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc func toggleOpenAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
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

    /// Letter in a rounded square: filled with the letter cut out, or outlined.
    private static func icon(_ letter: String, filled: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { rect in
            let box = rect.insetBy(dx: 1, dy: 1)
            let path = NSBezierPath(roundedRect: box, xRadius: 3.5, yRadius: 3.5)
            NSColor.black.set()
            if filled {
                path.fill()
                NSGraphicsContext.current?.compositingOperation = .destinationOut
            } else {
                path.lineWidth = 1.2
                path.stroke()
            }
            let text = NSAttributedString(string: letter, attributes: [
                .font: NSFont.systemFont(ofSize: 11, weight: .bold),
                .foregroundColor: NSColor.black,
            ])
            let size = text.size()
            text.draw(at: NSPoint(x: box.midX - size.width / 2, y: box.midY - size.height / 2))
            return true
        }
        image.isTemplate = true
        return image
    }

    private func update() {
        keyboard?.enabled = vietnamese
        item.button?.image = Self.icon(vietnamese ? "V" : "E", filled: vietnamese)
        modeItem.title = vietnamese ? "Switch to English" : "Switch to Telex"
    }
}
