import Testing
import Foundation
import CoreGraphics
@testable import QuadrantCore

@MainActor final class FakeEnv: DisplayEnvironment {
    var list: [DisplayInfo]; var current: [String: URL] = [:]; var sets: [(id: String, url: URL)] = []
    var failing: Set<String> = []
    init(_ l: [DisplayInfo]) { list = l }
    func displays() -> [DisplayInfo] { list }
    func currentWallpaper(for id: String) -> URL? { current[id] }
    func setWallpaper(_ url: URL, for id: String) throws {
        if failing.contains(id) { throw CocoaError(.fileNoSuchFile) }
        sets.append((id, url)); current[id] = url
    }
}
let d1 = DisplayInfo(id: "AAAAAAAA-1", name: "Built-in", spec: macbook, isBuiltin: true)
let d2 = DisplayInfo(id: "BBBBBBBB-2", name: "LG FHD", spec: portrait, isBuiltin: false)
let orig: URL = {                                   // 실제로 있는 파일이어야 되돌릴 수 있다
    let u = tempDir().appendingPathComponent("Original.png"); try! Data([0]).write(to: u); return u
}()
let gone = URL(fileURLWithPath: "/nonexistent/Mission Wallpaper.png")

/// 예전 버전이 화면들에 4분면을 그려 둔 상태를 만든다.
@MainActor func drawn(_ ds: [DisplayInfo], connected: [DisplayInfo]? = nil, original: URL = orig)
    -> (AppStore, FakeEnv, WallpaperRestorer, URL) {
    let store = AppStore(file: StateFile(directory: tempDir())); let env = FakeEnv(connected ?? ds); let out = tempDir()
    store.updateSettings { s in
        s.autoApply = true
        for d in ds { s.displays[d.id] = .init(enabled: true, position: .middle); s.originalWallpapers[d.id] = original.path }
    }
    for d in ds { env.current[d.id] = out.appendingPathComponent("quadrant-\(d.id.prefix(8))-1.png") }
    return (store, env, WallpaperRestorer(store: store, environment: env, outputDirectory: out), out)
}
@MainActor @Test func retirePutsEveryDrawnDisplayBackAndSwitchesOff() {
    let (store, env, r, _) = drawn([d1, d2]); r.retire()
    #expect(env.current[d1.id] == orig && env.current[d2.id] == orig)
    #expect(store.settings.autoApply == false)
    #expect(env.sets.allSatisfy { $0.url == orig })
}
@MainActor @Test func retireTwiceDoesNothingMore() {
    let (_, env, r, _) = drawn([d1]); r.retire(); let n = env.sets.count; r.retire()
    #expect(n == 1 && env.sets.count == n)
}
@MainActor @Test func aPictureTheUserPickedIsLeftAlone() {
    let (_, env, r, _) = drawn([d1]); let mine = URL(fileURLWithPath: "/tmp/mine.png"); env.current[d1.id] = mine
    r.retire()
    #expect(env.current[d1.id] == mine && env.sets.isEmpty)
}
@MainActor @Test func aDisplayThatWasNeverChosenIsLeftAlone() {
    let (store, env, r, out) = drawn([d1], connected: [d1, d2])
    store.updateSettings { $0.displays[d2.id] = .init(enabled: false, position: .middle) }
    let stale = out.appendingPathComponent("quadrant-old.png"); env.current[d2.id] = stale
    r.retire()
    #expect(env.current[d2.id] == stale && env.sets.map(\.id) == [d1.id])
}
@MainActor @Test func unpluggedDisplayIsPutBackWhenItReturns() {
    let (_, env, r, out) = drawn([d1, d2], connected: [d1]); r.retire()
    #expect(env.sets.map(\.id) == [d1.id])
    env.list = [d1, d2]; env.current[d2.id] = out.appendingPathComponent("quadrant-x.png"); r.restoreVisible()
    #expect(env.current[d2.id] == orig)
}
@MainActor @Test func otherSpacesArePutBackWhenVisited() {
    let (_, env, r, out) = drawn([d1]); r.retire()
    env.current[d1.id] = out.appendingPathComponent("quadrant-y.png"); r.restoreVisible()
    #expect(env.current[d1.id] == orig)
}
@MainActor @Test func aDisplaySwitchedOffEarlierIsStillPutBackOnOtherSpaces() {
    let (store, env, r, out) = drawn([d1])
    store.updateSettings { $0.autoApply = false; $0.restoreOnSight = [d1.id] }
    r.retire()
    #expect(env.current[d1.id] == orig)
    env.current[d1.id] = out.appendingPathComponent("quadrant-z.png"); r.restoreVisible()
    #expect(env.current[d1.id] == orig)
}
@MainActor @Test func copyIsUsedWhenTheUsersFileIsGone() throws {
    let (store, env, r, _) = drawn([d1], original: gone)
    let copy = tempDir().appendingPathComponent("original-copy.png"); try Data([1]).write(to: copy)
    store.updateSettings { $0.originalBackups[d1.id] = copy.path }
    r.retire()
    #expect(env.current[d1.id] == copy)
}
@MainActor @Test func displayWithNothingToGoBackToIsLeftAndListed() {
    let (store, env, r, _) = drawn([d1], original: gone); let before = env.current[d1.id]
    r.retire()
    #expect(env.current[d1.id] == before && env.sets.isEmpty)
    #expect(r.stuckDisplays() == [d1] && store.settings.autoApply == false)
}
@MainActor @Test func aFailingDisplayDoesNotStopTheOthers() {
    let (_, env, r, _) = drawn([d1, d2]); env.failing = [d1.id]; r.retire()
    #expect(env.current[d2.id] == orig && r.lastError != nil)
}
@MainActor @Test func retireWritesNoFiles() {
    let (_, _, r, out) = drawn([d1, d2]); r.retire()
    #expect((try? FileManager.default.contentsOfDirectory(atPath: out.path)) == [])
}
func files(_ dir: URL) -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).sorted() }
