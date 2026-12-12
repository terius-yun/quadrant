import Testing
import Foundation
@testable import QuadrantCore

@MainActor @Test func rapidCallsRunTheActionOnce() async throws {
    var runs = 0
    let d = Debouncer(delay: .milliseconds(30)) { runs += 1 }
    d.schedule(); d.schedule(); d.schedule()
    #expect(runs == 0)
    try await Task.sleep(for: .milliseconds(200))
    #expect(runs == 1)
}
@MainActor @Test func flushRunsAPendingActionAtOnceAndOnlyOnce() async throws {
    var runs = 0
    let d = Debouncer(delay: .seconds(30)) { runs += 1 }
    d.schedule(); d.flush()
    #expect(runs == 1)                                            // 앱이 꺼지기 직전에도 놓치지 않는다
    d.flush(); #expect(runs == 1)
    try await Task.sleep(for: .milliseconds(60)); #expect(runs == 1)
}
@MainActor @Test func flushWithNothingPendingDoesNothing() {
    var runs = 0
    let d = Debouncer(delay: .milliseconds(30)) { runs += 1 }
    d.flush()
    #expect(runs == 0)
}
