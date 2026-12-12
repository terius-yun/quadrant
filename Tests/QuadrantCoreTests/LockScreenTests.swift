import Testing
import Foundation
import CoreGraphics
@testable import QuadrantCore

let ratio = 1400.0 / 680.0
@Test(arguments: [CGSize(width: 1728, height: 1117), CGSize(width: 2560, height: 1440), CGSize(width: 3440, height: 1440),
                  CGSize(width: 1080, height: 1920)],
      LockPanelSize.allCases)
func panelIsCentredFixedRatioAndLeavesRoom(screen: CGSize, size: LockPanelSize) {
    let f = LockScreenLayout.panelFrame(in: screen, size: size)
    #expect(abs(f.width / f.height - ratio) < 0.001)
    #expect(abs(f.midX - screen.width / 2) < 0.5 && abs(f.midY - screen.height / 2) < 0.5)
    #expect(f.width <= screen.width * 0.9 + 0.5 && f.height <= screen.height * 0.45 + 0.5)
}
@Test(arguments: [CGSize(width: 1728, height: 1117), CGSize(width: 2560, height: 1440), CGSize(width: 3440, height: 1440),
                  CGSize(width: 1080, height: 1920)])
func biggerSettingIsBigger(screen: CGSize) {
    let w = LockPanelSize.allCases.map { LockScreenLayout.panelFrame(in: screen, size: $0).width }
    #expect(w[0] < w[1] && w[1] < w[2])
}
@Test func targetFallsBackToMainThenFirstThenNil() {
    #expect(LockScreenLayout.target(preferred: d2.id, displays: [d1, d2], mainID: d1.id) == d2)
    #expect(LockScreenLayout.target(preferred: "gone", displays: [d1, d2], mainID: d2.id) == d2)
    #expect(LockScreenLayout.target(preferred: nil, displays: [d1, d2], mainID: d2.id) == d2)
    #expect(LockScreenLayout.target(preferred: nil, displays: [d1, d2], mainID: nil) == d1)
    #expect(LockScreenLayout.target(preferred: d1.id, displays: [], mainID: nil) == nil)
}
@MainActor @Test func missingSymbolMeansNoLockScreenSpace() {
    let fake = UnsafeMutableRawPointer(bitPattern: 1)
    for missing in LockScreenSpace.requiredSymbols {
        #expect(LockScreenSpace(lookup: { $0 == missing ? nil : fake }) == nil)
    }
    #expect(LockScreenSpace.requiredSymbols.count == 5)
}
@MainActor @Test func theRealSystemHasEverySymbol() {
    // 이 Mac에서 확인된 동작을 고정한다. macOS가 바뀌어 실패하면 잠금화면 기능이 꺼진다는 뜻이다.
    #expect(LockScreenSpace() != nil)
}
@Test func settingsWithoutLockScreenKeyLoadWithDefaults() throws {
    let old = Data(#"{"board":{"items":[]},"settings":{"autoApply":true}}"#.utf8)
    let state = try JSONDecoder().decode(PersistedState.self, from: old)
    #expect(state.settings.lockScreen == LockScreenPreference())
    #expect(state.settings.lockScreen.enabled == false && state.settings.lockScreen.size == .medium)
}
@Test func lockScreenSettingsSurviveSaving() throws {
    var s = AppSettings(); s.lockScreen.enabled = true; s.lockScreen.displayID = "X"; s.lockScreen.size = .large
    let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(s))
    #expect(back.lockScreen == s.lockScreen)
}

// MARK: - When the panel may be seen

@Test func aLockNoticeTheSessionAgreesWithShowsThePanelAndTheUnlockNoticeHidesIt() {
    var s = LockPanelState()
    #expect(!s.visible && !s.watching)
    s.handle(.lockNotice); #expect(!s.visible && s.watching)       // 세션이 확인해 주기 전에는 보이지 않는다
    s.handle(.check(sessionLocked: true)); #expect(s.visible && s.watching)
    s.handle(.unlockNotice); #expect(!s.visible && !s.watching)
}
@Test func aMissedUnlockNoticeIsCaughtByTheSessionCheck() {
    var s = LockPanelState()
    s.handle(.lockNotice); s.handle(.check(sessionLocked: true)); #expect(s.visible)
    s.handle(.check(sessionLocked: false))                       // 풀렸는데 해제 알림이 오지 않았다
    #expect(!s.visible && !s.watching)
}
@Test func aLockNoticeTheSessionNeverAgreesWithShowsNothing() {
    var s = LockPanelState()
    s.handle(.lockNotice)                                        // 다른 프로그램이 흉내 낸 알림
    for _ in 0..<4 { s.handle(.check(sessionLocked: false)); #expect(!s.visible && s.watching) }
    s.handle(.check(sessionLocked: false))
    #expect(!s.visible && !s.watching)
    s.handle(.check(sessionLocked: true)); #expect(!s.visible)   // 그만둔 뒤에는 알림 없이 다시 켜지지 않는다
}
@Test func aSessionThatAgreesALittleLateStillShowsThePanel() {
    var s = LockPanelState()
    s.handle(.lockNotice); s.handle(.check(sessionLocked: false)); s.handle(.check(sessionLocked: true))
    #expect(s.visible && s.watching)
}
@Test func onlyALockNoticeEverShowsThePanel() {
    var s = LockPanelState()
    s.handle(.check(sessionLocked: true)); #expect(!s.visible)
    s.handle(.lockNotice); s.handle(.check(sessionLocked: true)); s.handle(.unlockNotice)
    s.handle(.check(sessionLocked: true))
    #expect(!s.visible && !s.watching)
}
@Test func lockingAgainAfterAMissedUnlockShowsItAgain() {
    var s = LockPanelState()
    s.handle(.lockNotice); s.handle(.check(sessionLocked: true)); s.handle(.check(sessionLocked: false))
    s.handle(.lockNotice); s.handle(.check(sessionLocked: true))
    #expect(s.visible && s.watching)
}

// MARK: - Which displays

@Test func allDisplaysMeansEveryConnectedOne() {
    var p = LockScreenPreference(); p.allDisplays = true; p.displayID = d1.id
    #expect(LockScreenLayout.targets(p, displays: [d1, d2], mainID: d1.id) == [d1, d2])
    #expect(LockScreenLayout.targets(p, displays: [], mainID: nil) == [])
}
@Test func oneDisplayFollowsTheSameFallbackAsBefore() {
    var p = LockScreenPreference(); p.displayID = d2.id
    #expect(LockScreenLayout.targets(p, displays: [d1, d2], mainID: d1.id) == [d2])
    #expect(LockScreenLayout.targets(p, displays: [d1], mainID: d1.id) == [d1])
    #expect(LockScreenLayout.targets(LockScreenPreference(), displays: [d1, d2], mainID: d2.id) == [d2])
    #expect(LockScreenLayout.targets(p, displays: [], mainID: nil) == [])
}

// MARK: - Settings written by hand or by another version

@Test func aLockScreenSettingWithMissingFieldsStillLoadsTheBoard() throws {
    let file = Data(#"{"board":{"items":[{"id":"44444444-4444-4444-8444-444444444444","text":"keep","quadrant":"doLater","createdAt":1}]},"settings":{"lockScreen":{"enabled":true}}}"#.utf8)
    let state = try JSONDecoder().decode(PersistedState.self, from: file)
    #expect(state.board.items.map(\.text) == ["keep"])
    #expect(state.settings.lockScreen.enabled && state.settings.lockScreen.size == .medium && !state.settings.lockScreen.allDisplays)
}
@Test func anUnknownPanelSizeFallsBackInsteadOfLosingTheFile() throws {
    let file = Data(#"{"board":{"items":[]},"settings":{"lockScreen":{"enabled":true,"size":"huge","allDisplays":true}}}"#.utf8)
    let state = try JSONDecoder().decode(PersistedState.self, from: file)
    #expect(state.settings.lockScreen.size == .medium && state.settings.lockScreen.enabled && state.settings.lockScreen.allDisplays)
}
@Test func allDisplaysSurvivesSaving() throws {
    var s = AppSettings(); s.lockScreen.allDisplays = true
    #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(s)).lockScreen.allDisplays)
}
