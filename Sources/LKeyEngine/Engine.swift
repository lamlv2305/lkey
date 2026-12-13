import Foundation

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
    /// true: hoà, thuỷ. false: hòa, thủy.
    public var modernTone: Bool

    var letters: [Letter] = []
    /// Keys as typed, used to restore the word when it stops being Vietnamese.
    var raw: [Letter] = []
    var tone: Tone = .none
    /// No more transforms until the next word.
    var literal = false

    public init(modernTone: Bool = false) {
        self.modernTone = modernTone
    }

    /// Returns nil when the key should pass through unchanged.
    public mutating func process(_ char: Character) -> KeyOutput? {
        guard let key = char.asciiValue, Letter(key: key).isLetter else {
            reset()
            return nil
        }
        let old = render()
        apply(Letter(key: key))
        return diff(old, render(), passthrough: old + [char])
    }

    /// Call when the user presses delete. Returns nil when the delete should pass through.
    public mutating func backspace() -> KeyOutput? {
        guard !letters.isEmpty else { return nil }
        let old = render()
        if literal {
            letters.removeLast()
        } else {
            // Deleting the toned vowel deletes the tone with it.
            if let s = parse(letters), toneIndex(s, letters) == letters.count - 1 {
                tone = .none
            }
            letters.removeLast()
            if !letters.contains(where: \.isVowel) { tone = .none }
            raw = displayLetters()
        }
        if letters.isEmpty { reset() }
        return diff(old, render(), passthrough: Array(old.dropLast()))
    }

    /// Call on word breaks, mouse clicks and app switches.
    public mutating func reset() {
        letters.removeAll(keepingCapacity: true)
        raw.removeAll(keepingCapacity: true)
        tone = .none
        literal = false
    }

    // MARK: - Keys

    private func action(for key: UInt8) -> Action? {
        switch Character(Unicode.Scalar(key)) {
        case "s": .tone(.acute)
        case "f": .tone(.grave)
        case "r": .tone(.hook)
        case "x": .tone(.tilde)
        case "j": .tone(.dot)
        case "z": .clearTone
        case "a", "e", "o": .circumflex(key)
        case "w": .horn
        case "d": .stroke
        default: nil
        }
    }

    private mutating func apply(_ key: Letter) {
        raw.append(key)
        if literal {
            letters.append(key)
            return
        }
        if let action = action(for: key.base), applyAction(action, key: key) { return }
        appendPlain(key)
    }

    private mutating func appendPlain(_ key: Letter) {
        var next = letters
        var letter = key
        // Typing "uwo" means "ươ".
        if letter.base == .o, let prev = next.last, prev.base == .u, prev.mark == .horn {
            letter.mark = .horn
            letter.auto = true
        }
        next.append(letter)
        if isValid(next, tone) {
            letters = next
        } else {
            letters = raw
            tone = .none
            literal = true
        }
    }

    /// Returns false when the action does not apply and the key should be typed as a letter.
    private mutating func applyAction(_ action: Action, key: Letter) -> Bool {
        switch action {
        case .tone(let t):
            guard let s = parse(letters), !s.nucleus.isEmpty else { return false }
            if tone == t {
                tone = .none
                undo(appending: key)
                return true
            }
            guard isValid(letters, t) else { return false }
            tone = t
            return true

        case .clearTone:
            guard tone != .none else { return false }
            tone = .none
            return true

        case .circumflex(let base):
            guard let s = parse(letters), let i = s.nucleus.last(where: { letters[$0].base == base })
            else { return false }
            if letters[i].mark == .circumflex {
                letters[i].mark = .none
                undo(appending: key)
                return true
            }
            var next = letters
            next[i].mark = .circumflex
            next[i].auto = false
            guard isValid(next, tone) else { return false }
            letters = next
            return true

        case .horn:
            return applyHorn(key: key)

        case .stroke:
            guard let first = letters.first, first.base == .d else { return false }
            if first.mark == .stroke {
                letters[0].mark = .none
                undo(appending: key)
                return true
            }
            var next = letters
            next[0].mark = .stroke
            guard isValid(next, tone) else { return false }
            letters = next
            return true
        }
    }

    /// w: ă, ơ, ư, ươ, or a standalone ư.
    private mutating func applyHorn(key: Letter) -> Bool {
        guard let s = parse(letters) else { return false }
        let n = s.nucleus

        // "uo" takes the horn on both letters: ươ.
        if let i = n.dropLast().first(where: { letters[$0].base == .u && letters[$0 + 1].base == .o }) {
            if letters[i].mark == .horn && letters[i + 1].mark == .horn {
                if letters[i + 1].auto {
                    letters[i + 1].auto = false
                    return true
                }
                for j in n where letters[j].mark == .horn { letters[j].mark = .none }
                undo(appending: key)
                return true
            }
            var next = letters
            next[i].mark = .horn
            next[i + 1].mark = .horn
            next[i + 1].auto = false
            guard isValid(next, tone) else { return false }
            letters = next
            return true
        }

        if let i = n.first(where: { letters[$0].mark == .breve || letters[$0].mark == .horn }) {
            if letters[i].auto {
                // "ww" gives a plain "w".
                letters[i] = key
                undo(appending: nil)
                return true
            }
            for j in n where letters[j].mark == .breve || letters[j].mark == .horn { letters[j].mark = .none }
            undo(appending: key)
            return true
        }

        for i in n.reversed() {
            let b = letters[i].base
            guard b == .a || b == .o || b == .u else { continue }
            let mark: Mark = b == .a ? .breve : .horn
            var next = letters
            next[i].mark = mark
            if isValid(next, tone) {
                letters = next
                return true
            }
        }

        var u = Letter(key: .u)
        u.upper = key.upper
        u.mark = .horn
        u.auto = true
        var next = letters
        next.append(u)
        guard isValid(next, tone) else { return false }
        letters = next
        return true
    }

    /// Freezes the word as shown, then types `key` as a plain letter.
    private mutating func undo(appending key: Letter?) {
        letters = displayLetters()
        tone = .none
        literal = true
        if let key { letters.append(key) }
    }

    // MARK: - Rendering

    private func displayLetters() -> [Letter] {
        guard !literal, let s = parse(letters) else { return letters }
        var out = letters
        if tone != .none, let t = toneIndex(s, letters) { out[t].tone = tone }
        // "ươ" with nothing after it is written "uơ" (thuở, huơ).
        let n = s.nucleus
        if n.count == 2, s.final.isEmpty,
           out[n.lowerBound].base == .u, out[n.lowerBound].mark == .horn,
           out[n.lowerBound + 1].mark == .horn {
            out[n.lowerBound].mark = .none
        }
        return out
    }

    private func render() -> [Character] {
        displayLetters().map(\.character)
    }

    private func diff(_ old: [Character], _ new: [Character], passthrough: [Character]) -> KeyOutput? {
        if new == passthrough { return nil }
        var p = 0
        while p < old.count, p < new.count, old[p] == new[p] { p += 1 }
        return KeyOutput(backspaces: old.count - p, text: String(new[p...]))
    }

    private func toneIndex(_ s: Syllable, _ w: [Letter]) -> Int? {
        let n = s.nucleus
        guard !n.isEmpty else { return nil }
        if let m = n.last(where: { w[$0].mark == .circumflex || w[$0].mark == .breve || w[$0].mark == .horn }) {
            return m
        }
        switch n.count {
        case 1:
            return n.lowerBound
        case 2:
            if !s.final.isEmpty { return n.lowerBound + 1 }
            let pair = (w[n.lowerBound].base, w[n.lowerBound + 1].base)
            let modernPair = pair == (.o, .a) || pair == (.o, .e) || pair == (.u, .y)
            return modernTone && modernPair ? n.lowerBound + 1 : n.lowerBound
        default:
            return n.lowerBound + 1
        }
    }
}

// MARK: - Model

enum Mark: UInt8, Sendable {
    case none, circumflex, breve, horn, stroke
}

enum Tone: UInt8, Sendable {
    case none, acute, grave, hook, tilde, dot
}

enum Action {
    case tone(Tone)
    case clearTone
    case circumflex(UInt8)
    case horn
    case stroke
}

struct Letter: Equatable, Sendable {
    /// Lowercase ASCII.
    var base: UInt8
    var mark: Mark = .none
    /// Only set on frozen (literal) words; normal words keep one tone for the whole word.
    var tone: Tone = .none
    var upper = false
    /// Mark added without its own key (standalone w, "uwo"); the next w or undo treats it differently.
    var auto = false

    init(key: UInt8) {
        if key >= UInt8(ascii: "A") && key <= UInt8(ascii: "Z") {
            base = key + 32
            upper = true
        } else {
            base = key
        }
    }

    var isVowel: Bool {
        switch base {
        case .a, .e, .i, .o, .u, .y: true
        default: false
        }
    }

    var isLetter: Bool { base >= .a && base <= UInt8(ascii: "z") }

    var character: Character {
        let key = Int(base) << 16 | Int(mark.rawValue) << 8 | Int(tone.rawValue)
        if let c = (upper ? Glyphs.upper : Glyphs.lower)[key] { return c }
        let scalar = Unicode.Scalar(upper ? base - 32 : base)
        return Character(scalar)
    }
}

extension UInt8 {
    static let a = UInt8(ascii: "a"), d = UInt8(ascii: "d"), e = UInt8(ascii: "e"),
               i = UInt8(ascii: "i"), o = UInt8(ascii: "o"), u = UInt8(ascii: "u"),
               y = UInt8(ascii: "y")
}

/// Precomposed characters for every letter that has a mark or tone.
enum Glyphs {
    static let lower: [Int: Character] = build(upper: false)
    static let upper: [Int: Character] = build(upper: true)

    private static func build(upper: Bool) -> [Int: Character] {
        let marks: [(UInt8, [Mark])] = [
            (.a, [.none, .breve, .circumflex]), (.e, [.none, .circumflex]),
            (.i, [.none]), (.o, [.none, .circumflex, .horn]),
            (.u, [.none, .horn]), (.y, [.none]),
        ]
        let markScalar: [Mark: String] = [.none: "", .circumflex: "\u{302}", .breve: "\u{306}", .horn: "\u{31B}"]
        let toneScalar: [Tone: String] = [
            .none: "", .acute: "\u{301}", .grave: "\u{300}", .hook: "\u{309}", .tilde: "\u{303}", .dot: "\u{323}",
        ]
        let tones: [Tone] = [.none, .acute, .grave, .hook, .tilde, .dot]
        var table: [Int: Character] = [:]
        func add(_ base: UInt8, _ mark: Mark, _ tone: Tone, _ s: String) {
            let text = (upper ? s.uppercased() : s).precomposedStringWithCanonicalMapping
            table[Int(base) << 16 | Int(mark.rawValue) << 8 | Int(tone.rawValue)] = Character(text)
        }
        for (base, ms) in marks {
            for m in ms {
                for t in tones where m != .none || t != .none {
                    add(base, m, t, String(Unicode.Scalar(base)) + markScalar[m]! + toneScalar[t]!)
                }
            }
        }
        add(.d, .stroke, .none, "đ")
        return table
    }
}

// MARK: - Spelling

struct Syllable {
    var nucleus: Range<Int>
    var final: Range<Int>
}

private enum FinalRule {
    case none, any, required
}

private let validInitials: Set<String> = [
    "", "b", "c", "ch", "d", "đ", "g", "gh", "gi", "h", "k", "kh", "l", "m", "n", "ng", "ngh",
    "nh", "p", "ph", "q", "qu", "r", "s", "t", "th", "tr", "v", "x",
]

private let validFinals: Set<String> = ["", "c", "ch", "m", "n", "ng", "nh", "p", "t"]

private let nuclei: [([(UInt8, Mark)], FinalRule)] = {
    let groups: [(FinalRule, [String])] = [
        (.none, ["ai", "ao", "au", "ay", "âu", "ây", "eo", "êu", "ia", "iu", "oi", "ôi", "ơi", "ua", "ui",
                 "uơ", "ưa", "ưi", "ưu", "iêu", "yêu", "oai", "oay", "oeo", "uây", "uôi", "ươi", "ươu",
                 "uya", "uyu"]),
        (.any, ["a", "e", "ê", "i", "o", "ô", "ơ", "u", "ư", "y", "oa", "oe", "uê", "uy"]),
        (.required, ["ă", "â", "iê", "yê", "oă", "uâ", "uô", "ươ", "uyê", "oo"]),
    ]
    let marked: [Character: (UInt8, Mark)] = [
        "ă": (.a, .breve), "â": (.a, .circumflex), "ê": (.e, .circumflex),
        "ô": (.o, .circumflex), "ơ": (.o, .horn), "ư": (.u, .horn),
    ]
    return groups.flatMap { rule, list in
        list.map { s in (s.map { marked[$0] ?? ($0.asciiValue!, .none) }, rule) }
    }
}()

private func spell(_ w: ArraySlice<Letter>) -> String {
    String(w.map { $0.mark == .stroke ? "đ" : Character(Unicode.Scalar($0.base)) })
}

/// Splits a word into initial, vowel cluster and final. Nil if it can't be (the start of) a syllable.
func parse(_ w: [Letter]) -> Syllable? {
    var i = 0
    while i < w.count, !w[i].isVowel {
        guard w[i].isLetter else { return nil }
        i += 1
    }
    var initial = spell(w[0..<i])
    if initial == "q", i < w.count, w[i].base == .u, w[i].mark == .none {
        initial = "qu"
        i += 1
    } else if initial == "g", i + 1 < w.count, w[i].base == .i, w[i].mark == .none, w[i + 1].isVowel {
        initial = "gi"
        i += 1
    }
    guard validInitials.contains(initial), initial != "q" || i == w.count else { return nil }

    let start = i
    while i < w.count, w[i].isVowel { i += 1 }
    let end = i
    while i < w.count, !w[i].isVowel {
        guard w[i].isLetter else { return nil }
        i += 1
    }
    guard i == w.count, validFinals.contains(spell(w[end...])) else { return nil }
    return Syllable(nucleus: start..<end, final: end..<w.count)
}

private func isValid(_ w: [Letter], _ tone: Tone) -> Bool {
    guard let s = parse(w) else { return false }
    if s.nucleus.isEmpty { return tone == .none }

    let n = w[s.nucleus]
    let hasFinal = !s.final.isEmpty
    // An unmarked letter still matches its marked forms: the mark may come later.
    let nucleusOK = nuclei.contains { pattern, rule in
        pattern.count == n.count
            && zip(pattern, n).allSatisfy { p, l in p.0 == l.base && (p.1 == l.mark || l.mark == .none) }
            && (rule != .none || !hasFinal)
    }
    guard nucleusOK else { return false }

    // Words ending in c, ch, p, t only take sắc or nặng.
    if ["c", "ch", "p", "t"].contains(spell(w[s.final])), tone == .grave || tone == .hook || tone == .tilde {
        return false
    }
    return true
}
