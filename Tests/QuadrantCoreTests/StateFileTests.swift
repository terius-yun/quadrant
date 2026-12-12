import Testing
import Foundation
@testable import QuadrantCore

func tempDir() -> URL {
    let u = FileManager.default.temporaryDirectory.appendingPathComponent("quadrant-test-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u
}
@Test func missingFileLoadsEmptyState() {
    #expect(StateFile(directory: tempDir()).load() == PersistedState())
}
@MainActor @Test func everyMutationIsRestoredByANewStore() {
    let dir = tempDir()
    let s1 = AppStore(file: StateFile(directory: dir))
    let a = s1.add("보고서 초안", to: .tackleFirst)!; let b = s1.add("b", to: .tackleFirst)!
    s1.move(a, to: .planAhead, at: 0); s1.updateText(a, "보고서 최종"); s1.complete(b)
    s1.updateSettings { $0.autoApply = true; $0.displays["D1"] = .init(enabled: true, position: .bottom) }
    let s2 = AppStore(file: StateFile(directory: dir))
    #expect(s2.board == s1.board)
    #expect(s2.board.active(in: .planAhead).map(\.text) == ["보고서 최종"])
    #expect(s2.board.completed.map(\.id) == [b])
    #expect(s2.settings.displays["D1"] == .init(enabled: true, position: .bottom))
    #expect(s1.lastSaveError == nil)
}
@MainActor @Test func onChangeFiresOncePerMutationAndNotForNoOps() {
    let s = AppStore(file: StateFile(directory: tempDir())); var n = 0; s.onChange = { n += 1 }
    let a = s.add("a", to: .doLater)!; s.add("  ", to: .doLater); s.updateText(a, ""); s.complete(UUID())
    #expect(n == 1)
}
@Test func corruptFileIsPreservedNotOverwritten() throws {
    let dir = tempDir(); let f = StateFile(directory: dir)
    try Data("{ not json".utf8).write(to: f.fileURL)
    #expect(f.load() == PersistedState())
    try f.save(PersistedState())
    let kept = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix("state.corrupt-") }
    #expect(kept.count == 1)
    #expect(try String(contentsOf: dir.appendingPathComponent(kept[0]), encoding: .utf8) == "{ not json")
}
@Test func saveCreatesDirectoryAndLeavesNoTempFiles() throws {
    let dir = tempDir().appendingPathComponent("nested/deeper")
    try StateFile(directory: dir).save(PersistedState())
    #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path) == ["state.json"])
}
@MainActor @Test func moveBesideIsSavedLikeAnyOtherChange() {
    let dir = tempDir(); let s = AppStore(file: StateFile(directory: dir)); var n = 0
    let a = s.add("a", to: .tackleFirst)!; let b = s.add("b", to: .planAhead)!
    s.onChange = { n += 1 }
    s.move(a, beside: b, after: true)
    #expect(n == 1)
    #expect(AppStore(file: StateFile(directory: dir)).board.active(in: .planAhead).map(\.id) == [b, a])
}

// MARK: - 리뷰에서 나온 경우들

@Test func loadSaysWhatItFound() throws {
    let dir = tempDir(); let f = StateFile(directory: dir)
    #expect(f.loadWithOutcome().outcome == .missing)
    try f.save(PersistedState())
    #expect(f.loadWithOutcome().outcome == .loaded)
    try Data("{ not json".utf8).write(to: f.fileURL)
    guard case .setAside(let kept) = f.loadWithOutcome().outcome else { Issue.record("expected setAside"); return }
    #expect(kept.lastPathComponent.hasPrefix("state.corrupt-") && FileManager.default.fileExists(atPath: kept.path))
}
@MainActor @Test func aFileThatCannotBeSetAsideIsNeverOverwritten() throws {
    let dir = tempDir(); let f = StateFile(directory: dir)
    try Data("{ not json".utf8).write(to: f.fileURL)
    try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: f.fileURL.path)   // 옮길 수 없는 파일
    defer { try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: f.fileURL.path) }
    let store = AppStore(file: f)
    #expect(store.loadOutcome == .unreadable)
    store.add("새 할 일", to: .doLater)
    #expect(store.lastSaveError != nil)
    #expect(try String(contentsOf: f.fileURL, encoding: .utf8) == "{ not json")
}
@MainActor @Test func storeRemembersThatOldDataWasSetAside() throws {
    let dir = tempDir(); let f = StateFile(directory: dir)
    try Data("{ not json".utf8).write(to: f.fileURL)
    let store = AppStore(file: f)
    guard case .setAside = store.loadOutcome else { Issue.record("expected setAside"); return }
    store.add("계속 쓸 수 있다", to: .doLater)
    #expect(store.lastSaveError == nil && AppStore(file: f).board.items.count == 1)
}
@Test func onlyOneInstanceCanHoldTheDataFolder() {
    let dir = tempDir()
    var first: InstanceLock? = InstanceLock(directory: dir)
    #expect(first != nil)
    #expect(InstanceLock(directory: dir) == nil)             // 두 번째 실행은 거절된다
    #expect(InstanceLock(directory: tempDir()) != nil)       // 다른 폴더는 상관없다
    first = nil
    #expect(InstanceLock(directory: dir) != nil)             // 먼저 것이 끝나면 다시 잡을 수 있다
}
@MainActor @Test func aFileThatCannotBeReadIsLeftAlone() throws {
    let dir = tempDir(); let f = StateFile(directory: dir)
    var state = PersistedState(); state.board.add("지키고 싶은 할 일", to: .tackleFirst); try f.save(state)
    let before = try Data(contentsOf: f.fileURL)
    try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: f.fileURL.path)   // 읽기 권한이 없다
    let store = AppStore(file: f)
    #expect(store.loadOutcome == .unreadable)
    store.add("새 할 일", to: .doLater)
    #expect(store.lastSaveError != nil)
    try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: f.fileURL.path)
    #expect(try Data(contentsOf: f.fileURL) == before)
    #expect(files(dir) == ["state.json"])                    // 손상된 파일로 취급해 옮기지도 않는다
}

@Test func readBoardReturnsWhatWasSaved() throws {
    let file = StateFile(directory: tempDir())
    var board = BoardState(); _ = board.add("a", to: .planAhead)
    try file.save(PersistedState(board: board, settings: AppSettings()))
    #expect(file.readBoard() == board)
}
@Test func readBoardOfMissingFileIsNilAndCreatesNothing() {
    let dir = tempDir().appendingPathComponent("none")
    #expect(StateFile(directory: dir).readBoard() == nil)
    #expect(!FileManager.default.fileExists(atPath: dir.path))
}
@Test func readBoardOfGarbageIsNilAndLeavesTheFileAlone() throws {
    let file = StateFile(directory: tempDir()); let garbage = Data("{not json".utf8)
    try garbage.write(to: file.fileURL)
    #expect(file.readBoard() == nil)
    #expect(try Data(contentsOf: file.fileURL) == garbage)
    #expect(try FileManager.default.contentsOfDirectory(atPath: file.directory.path) == ["state.json"])
}

@MainActor @Test func aFirstRunWritesTheFileSoTheWidgetCanReadIt() {
    let file = StateFile(directory: tempDir().appendingPathComponent("fresh"))
    let store = AppStore(file: file)
    #expect(file.readBoard() == nil)
    store.writeIfMissing()
    #expect(file.readBoard() == BoardState())
}
@MainActor @Test func writeIfMissingNeverTouchesAFileThatIsThere() throws {
    let file = StateFile(directory: tempDir())
    var board = BoardState(); _ = board.add("keep", to: .doLater)
    try file.save(PersistedState(board: board, settings: AppSettings()))
    let saved = try Data(contentsOf: file.fileURL)
    AppStore(file: file).writeIfMissing()
    #expect(try Data(contentsOf: file.fileURL) == saved)
}
@MainActor @Test func aFileSetAsideIsKeptWhenTheEmptyOneIsWritten() throws {
    let file = StateFile(directory: tempDir()); let garbage = Data("{not json".utf8)
    try garbage.write(to: file.fileURL)
    let store = AppStore(file: file)
    guard case .setAside(let aside) = store.loadOutcome else { Issue.record("expected the file to be set aside"); return }
    store.writeIfMissing()
    #expect(try Data(contentsOf: aside) == garbage)
    #expect(file.readBoard() == BoardState())
}
