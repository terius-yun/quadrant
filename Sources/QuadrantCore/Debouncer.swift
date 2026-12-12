import Foundation

/// Runs an action once things have been quiet for a moment, however often it was asked for.
@MainActor
public final class Debouncer {
    private let delay: Duration
    private let action: @MainActor () -> Void
    private var pending: Task<Void, Never>?

    public init(delay: Duration, action: @escaping @MainActor () -> Void) {
        self.delay = delay
        self.action = action
    }

    public func schedule() {
        pending?.cancel()
        pending = Task { [weak self, delay] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self else { return }
            self.pending = nil
            self.action()
        }
    }

    /// Runs the action now if one is waiting. For moments that cannot wait, like the app quitting.
    public func flush() {
        guard let pending else { return }
        pending.cancel()
        self.pending = nil
        action()
    }
}
