import AppKit
import Carbon.HIToolbox
import LKeyEngine

/// Sees every key press in the system and types Vietnamese in its place. Needs Accessibility permission.
/// Only used on the main thread: the tap runs on the main run loop.
final class KeyboardTap: @unchecked Sendable {
    var enabled = false {
        didSet { engine.reset() }
    }

    /// Marks events we post, so we never handle our own output.
    private static let marker: Int64 = 0x4C4B_4559

    /// Apps whose address bar autocompletes and selects the guessed text, which eats our first delete.
    private static let browsers: Set<String> = [
        "com.apple.Safari", "com.google.Chrome", "com.google.Chrome.canary", "com.brave.Browser",
        "com.microsoft.edgemac", "company.thebrowser.Browser", "org.mozilla.firefox",
        "com.operasoftware.Opera", "com.vivaldi.Vivaldi", "org.chromium.Chromium",
    ]

    private var engine = Engine()
    private var inBrowser = false
    private var tap: CFMachPort?
    private var waitForPermission: Timer?
    private let source = CGEventSource(stateID: .privateState)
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
                guard let self, AXIsProcessTrusted() else { return }
                self.waitForPermission?.invalidate()
                self.start()
            }
        }
    }

    /// Call when the frontmost app changes.
    func appChanged(_ bundleID: String?) {
        engine.reset()
        inBrowser = bundleID.map(Self.browsers.contains) ?? false
    }

    private func start() {
        let types: [CGEventType] = [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | 1 << $1.rawValue }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { proxy, type, event, userInfo in
                Unmanaged<KeyboardTap>.fromOpaque(userInfo!).takeUnretainedValue().handle(proxy, type, event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return }
        self.tap = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
    }

    private func handle(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        case .keyDown:
            break
        default:
            // A click may have moved the caret.
            engine.reset()
            return pass
        }
        if event.getIntegerValueField(.eventSourceUserData) == Self.marker { return pass }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let modifiers = event.flags.intersection([.maskCommand, .maskAlternate, .maskControl, .maskShift])
        if keyCode == toggleKeyCode && modifiers == toggleModifiers {
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                MainActor.assumeIsolated { onToggle() }
            }
            return nil
        }
        guard enabled else { return pass }
        guard modifiers.subtracting(.maskShift).isEmpty else {
            engine.reset()
            return pass
        }

        let output: KeyOutput?
        if keyCode == kVK_Delete {
            output = engine.backspace()
        } else if let char = character(of: event) {
            output = engine.process(char)
        } else {
            engine.reset()
            output = nil
        }
        guard let output else { return pass }
        send(output, proxy)
        return nil
    }

    private func character(of event: CGEvent) -> Character? {
        var length = 0
        var buffer: [UniChar] = [0, 0, 0, 0]
        event.keyboardGetUnicodeString(maxStringLength: buffer.count, actualStringLength: &length, unicodeString: &buffer)
        guard length == 1, let scalar = Unicode.Scalar(buffer[0]) else { return nil }
        return Character(scalar)
    }

    private func send(_ output: KeyOutput, _ proxy: CGEventTapProxy) {
        var backspaces = output.backspaces
        if inBrowser && backspaces > 0 {
            // Typing a placeholder replaces any selected autocomplete text; one more delete removes it.
            post(keyCode: 0, text: [0x202F], proxy)
            backspaces += 1
        }
        for _ in 0..<backspaces {
            post(keyCode: CGKeyCode(kVK_Delete), text: nil, proxy)
        }
        if !output.text.isEmpty {
            post(keyCode: 0, text: Array(output.text.utf16), proxy)
        }
    }

    private func post(keyCode: CGKeyCode, text: [UniChar]?, _ proxy: CGEventTapProxy) {
        for down in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: down) else { continue }
            if let text { event.keyboardSetUnicodeString(stringLength: text.count, unicodeString: text) }
            event.flags = []
            event.setIntegerValueField(.eventSourceUserData, value: Self.marker)
            event.tapPostEvent(proxy)
        }
    }
}
