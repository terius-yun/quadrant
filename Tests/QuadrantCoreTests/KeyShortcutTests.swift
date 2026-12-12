import Testing
import Foundation
@testable import QuadrantCore

@Test func theDefaultShortcutIsOptionShiftSpace() {
    let s = KeyShortcut.quickAddDefault
    #expect(s.display == "⌥⇧Space" && s.isValid)
    #expect(s.keyCode == 49 && s.modifiers == KeyShortcut.option | KeyShortcut.shift)
}
@Test func modifiersAreShownInTheUsualMacOrder() {
    let all = KeyShortcut.control | KeyShortcut.option | KeyShortcut.shift | KeyShortcut.command
    #expect(KeyShortcut(keyCode: 40, modifiers: all, keyLabel: "K").display == "⌃⌥⇧⌘K")
    #expect(KeyShortcut(keyCode: 40, modifiers: KeyShortcut.command, keyLabel: "K").display == "⌘K")
}
@Test func aShortcutNeedsCommandControlOrOption() {
    #expect(!KeyShortcut(keyCode: 40, modifiers: 0, keyLabel: "K").isValid)                    // 글자만: 타이핑을 막는다
    #expect(!KeyShortcut(keyCode: 40, modifiers: KeyShortcut.shift, keyLabel: "K").isValid)    // Shift만: 대문자 입력
    #expect(KeyShortcut(keyCode: 40, modifiers: KeyShortcut.control, keyLabel: "K").isValid)
    #expect(!KeyShortcut(keyCode: 40, modifiers: KeyShortcut.control, keyLabel: "").isValid)
}
@Test func settingsWithoutAShortcutUseTheDefault() throws {
    let old = Data(#"{"board":{"items":[]},"settings":{}}"#.utf8)
    #expect(try JSONDecoder().decode(PersistedState.self, from: old).settings.quickAddShortcut == .quickAddDefault)
}
@Test func aStoredShortcutThatCannotWorkFallsBackWithoutLosingTheFile() throws {
    let bad = Data(#"{"board":{"items":[]},"settings":{"quickAddShortcut":{"keyCode":40,"modifiers":0,"keyLabel":"K"}}}"#.utf8)
    #expect(try JSONDecoder().decode(PersistedState.self, from: bad).settings.quickAddShortcut == .quickAddDefault)
    let broken = Data(#"{"board":{"items":[]},"settings":{"quickAddShortcut":"nonsense"}}"#.utf8)
    #expect(try JSONDecoder().decode(PersistedState.self, from: broken).settings.quickAddShortcut == .quickAddDefault)
}
@Test func aChosenShortcutSurvivesSaving() throws {
    var s = AppSettings(); s.quickAddShortcut = KeyShortcut(keyCode: 40, modifiers: KeyShortcut.control | KeyShortcut.option, keyLabel: "K")
    #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(s)).quickAddShortcut == s.quickAddShortcut)
}
