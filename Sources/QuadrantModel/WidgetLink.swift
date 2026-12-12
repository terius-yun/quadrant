import Foundation

/// What a tap in a widget asks the app to do, carried as a `quadrant://` URL.
public enum WidgetLink: Equatable, Sendable {
    /// Open the board window.
    case board
    /// Mark one item as done.
    case complete(UUID)

    public static let scheme = "quadrant"
    /// Distributed notification the widget posts while the app is running. Its object is the item's UUID string.
    public static let completeNotification = "app.quadrant.Quadrant.complete"

    public var url: URL {
        switch self {
        case .board: URL(string: "\(Self.scheme)://board")!
        case .complete(let id): URL(string: "\(Self.scheme)://complete/\(id.uuidString)")!
        }
    }

    public init?(url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch (url.host, parts.count) {
        case ("board", 0):
            self = .board
        case ("complete", 1):
            guard let id = UUID(uuidString: parts[0]) else { return nil }
            self = .complete(id)
        default:
            return nil
        }
    }
}
