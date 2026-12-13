public enum InputMethod: Sendable {
    case telex
    case vni
}

/// What the app must do after a key: delete `backspaces` characters, then type `text`.
public struct KeyOutput: Equatable, Sendable {
    public var backspaces: Int
    public var text: String

    public init(backspaces: Int, text: String) {
        self.backspaces = backspaces
        self.text = text
    }
}

public struct Engine: Sendable {
    public var method: InputMethod

    public init(method: InputMethod = .telex) {
        self.method = method
    }

    /// Returns nil when the key should pass through unchanged.
    public mutating func process(_ char: Character) -> KeyOutput? {
        nil
    }

    /// Call on word breaks, mouse clicks and app switches.
    public mutating func reset() {}
}
