import AppKit

/// Sees every key press in the system. Needs Accessibility permission.
@MainActor
final class KeyboardTap {
    private var tap: CFMachPort?
    private var waitForPermission: Timer?
    private let toggleKeyCode: Int64
    private let toggleModifiers: CGEventFlags
    private let onToggle: @MainActor () -> Void

    init(toggleKeyCode: Int, toggleModifiers: UInt64, onToggle: @escaping @MainActor () -> Void) {
        self.toggleKeyCode = Int64(toggleKeyCode)
        self.toggleModifiers = CGEventFlags(rawValue: toggleModifiers)
        self.onToggle = onToggle

        let prompt = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        if AXIsProcessTrustedWithOptions(prompt) {
            start()
        } else {
            waitForPermission = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, AXIsProcessTrusted() else { return }
                    self.waitForPermission?.invalidate()
                    self.start()
                }
            }
        }
    }

    private func start() {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, userInfo in
                let me = Unmanaged<KeyboardTap>.fromOpaque(userInfo!).takeUnretainedValue()
                let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
                let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
                let flags = event.flags
                let swallow = MainActor.assumeIsolated {
                    me.handle(type, keyCode: keyCode, flags: flags, isRepeat: isRepeat)
                }
                return swallow ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return }
        self.tap = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
    }

    /// Returns true to swallow the key.
    private func handle(_ type: CGEventType, keyCode: Int64, flags: CGEventFlags, isRepeat: Bool) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        let modifiers = flags.intersection([.maskCommand, .maskAlternate, .maskControl, .maskShift])
        guard keyCode == toggleKeyCode, modifiers == toggleModifiers else { return false }
        if !isRepeat { onToggle() }
        return true
    }
}
