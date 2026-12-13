import Testing
@testable import LKeyEngine

@Test func plainLettersPassThrough() {
    var engine = Engine()
    #expect(engine.process("b") == nil)
}
