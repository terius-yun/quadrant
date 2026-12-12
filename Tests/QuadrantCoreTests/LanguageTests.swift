import Testing
import Foundation
@testable import QuadrantCore

@Test func theLanguageFollowsTheSystemUnlessChosen() throws {
    #expect(AppSettings().language == .system)
    let old = Data(#"{"board":{"items":[]},"settings":{}}"#.utf8)
    #expect(try JSONDecoder().decode(PersistedState.self, from: old).settings.language == .system)
}
@Test func anUnknownLanguageFallsBackWithoutLosingTheFile() throws {
    let odd = Data(#"{"board":{"items":[]},"settings":{"language":"tlh"}}"#.utf8)
    #expect(try JSONDecoder().decode(PersistedState.self, from: odd).settings.language == .system)
}
@Test func aChosenLanguageSurvivesSaving() throws {
    var s = AppSettings(); s.language = .ko
    #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(s)).language == .ko)
}
@Test func onlyAChosenLanguageNamesALocale() {
    #expect(AppLanguage.system.localeIdentifier == nil)
    #expect(AppLanguage.en.localeIdentifier == "en" && AppLanguage.ko.localeIdentifier == "ko")
}
