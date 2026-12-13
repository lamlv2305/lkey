import AppKit
import Carbon.HIToolbox

UserDefaults.standard.register(defaults: [
    Settings.vietnamese: true,
    Settings.toggleKeyCode: kVK_ANSI_Z,
    Settings.toggleModifiers: Int(CGEventFlags.maskAlternate.rawValue),
])

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = StatusController()
app.run()
