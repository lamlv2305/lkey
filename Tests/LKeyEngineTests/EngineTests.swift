import Testing
@testable import LKeyEngine

/// Types `keys` into a fake text field and returns its text. "<" is the delete key.
func type(_ keys: String, modern: Bool = false) -> String {
    var engine = Engine(modernTone: modern)
    var screen: [Character] = []
    for ch in keys {
        let out = ch == "<" ? engine.backspace() : engine.process(ch)
        if let out {
            screen.removeLast(out.backspaces)
            screen += Array(out.text)
        } else if ch == "<" {
            if !screen.isEmpty { screen.removeLast() }
        } else {
            screen.append(ch)
        }
    }
    return String(screen)
}

@Test func plainLetterPassesThrough() {
    var engine = Engine()
    #expect(engine.process("b") == nil)
}

@Test func toneKeyReplacesVowel() {
    var engine = Engine()
    #expect(engine.process("a") == nil)
    #expect(engine.process("s") == KeyOutput(backspaces: 1, text: "á"))
}

@Test(arguments: [
    ("as", "á"), ("af", "à"), ("ar", "ả"), ("ax", "ã"), ("aj", "ạ"), ("asz", "a"), ("asf", "à"),
    ("aa", "â"), ("aw", "ă"), ("ee", "ê"), ("oo", "ô"), ("ow", "ơ"), ("uw", "ư"), ("w", "ư"), ("dd", "đ"),
])
func telexBasics(keys: String, expected: String) {
    #expect(type(keys) == expected)
}

@Test(arguments: [
    ("tieengs", "tiếng"), ("tiengse", "tiếng"), ("vieetj nam", "việt nam"), ("xin chaof", "xin chào"),
    ("dduwowcj", "được"), ("dduowcj", "được"), ("nguwowif", "người"), ("nguwoif", "người"), ("nguoiwf", "người"),
    ("muwa", "mưa"), ("muaw", "mưa"), ("quawng", "quăng"), ("quys", "quý"), ("gif", "gì"), ("giuwax", "giữa"),
    ("thuowr", "thuở"), ("huow", "huơ"), ("huowng", "hương"), ("huouw", "hươu"), ("uwu", "ưu"),
    ("chuyeenj", "chuyện"), ("khuyeen", "khuyên"), ("nguyeenx", "nguyễn"), ("xoays", "xoáy"), ("hoaif", "hoài"),
    ("ddi", "đi"), ("Ddi", "Đi"), ("DDi", "Đi"), ("VIEETJ", "VIỆT"), ("tw", "tư"), ("nhwngx", "những"),
    ("tooi", "tôi"), ("toois", "tối"), ("gaf", "gà"), ("hoanf", "hoàn"), ("hoasn", "hoán"),
    ("muoons", "muốn"), ("chaof,", "chào,"),
])
func telexWords(keys: String, expected: String) {
    #expect(type(keys) == expected)
}

@Test(arguments: [
    ("hoaf", "hòa", "hoà"), ("thuyr", "thủy", "thuỷ"), ("khoer", "khỏe", "khoẻ"), ("hoanf", "hoàn", "hoàn"),
])
func toneStyle(keys: String, old: String, modern: String) {
    #expect(type(keys) == old)
    #expect(type(keys, modern: true) == modern)
}

@Test(arguments: [
    ("ass", "as"), ("asss", "ass"), ("aaa", "aa"), ("AAA", "AA"), ("ddd", "dd"), ("aww", "aw"), ("ww", "w"),
])
func telexUndo(keys: String, expected: String) {
    #expect(type(keys) == expected)
}

@Test(arguments: [
    "class", "book", "google", "hello", "windows", "string", "facebook", "baft",
])
func nonVietnameseWordsStayAsTyped(keys: String) {
    #expect(type(keys) == keys)
}

@Test(arguments: [
    ("tieengs<", "tiến"), ("hoans<", "hóa"), ("thuwowng<<", "thuơ"), ("thuwowng<<<", "thư"), ("as<", ""), ("tieen<ngs", "tiếng"),
    ("hoaf<", "hò"),
])
func backspace(keys: String, expected: String) {
    #expect(type(keys) == expected)
}
