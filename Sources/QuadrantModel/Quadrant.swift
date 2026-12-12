import Foundation

/// The four cells of the matrix, in reading order (top-left, top-right, bottom-left, bottom-right).
public enum Quadrant: String, Codable, CaseIterable, Sendable {
    case tackleFirst, planAhead, respondAsNeeded, doLater

    public var title: String {
        switch self {
        case .tackleFirst: "Tackle First"
        case .planAhead: "Plan Ahead"
        case .respondAsNeeded: "Respond as Needed"
        case .doLater: "Do Later"
        }
    }

    /// The quadrant after this one in reading order, going round from the last to the first.
    public var next: Quadrant { step(1) }
    public var previous: Quadrant { step(-1) }

    private func step(_ by: Int) -> Quadrant {
        let all = Quadrant.allCases
        let index = all.firstIndex(of: self) ?? 0
        return all[(index + by + all.count) % all.count]
    }
}

/// Fixed on-screen wording shared by the app and the wallpaper.
public enum Copy {
    public static let highUrgency = "High Urgency"
    public static let lowUrgency = "Low Urgency"
    public static let highImportance = "High Importance"
    public static let lowImportance = "Low Importance"

    public static func more(_ n: Int) -> String { "+\(n) more" }
}
