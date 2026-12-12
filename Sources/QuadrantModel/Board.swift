import Foundation

public struct TodoItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var text: String
    public var quadrant: Quadrant
    public var createdAt: Date
    public var completedAt: Date?

    public init(id: UUID = UUID(), text: String, quadrant: Quadrant, createdAt: Date = .now, completedAt: Date? = nil) {
        self.id = id
        self.text = text
        self.quadrant = quadrant
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}

/// All to-dos. The array order is the order inside each quadrant.
public struct BoardState: Codable, Equatable, Sendable {
    public var items: [TodoItem]

    public init(items: [TodoItem] = []) { self.items = items }

    public func active(in q: Quadrant) -> [TodoItem] {
        items.filter { $0.quadrant == q && $0.completedAt == nil }
    }

    public var completed: [TodoItem] {
        items.filter { $0.completedAt != nil }.sorted { $0.completedAt! > $1.completedAt! }
    }

    /// Adds to the bottom of the quadrant. Returns nil when the text is empty after trimming.
    @discardableResult
    public mutating func add(_ text: String, to q: Quadrant, now: Date = .now) -> UUID? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let item = TodoItem(text: trimmed, quadrant: q, createdAt: now)
        items.append(item)
        return item.id
    }

    /// Returns false (and changes nothing) when the id is unknown or the text is empty after trimming.
    @discardableResult
    public mutating func updateText(_ id: UUID, _ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = items.firstIndex(where: { $0.id == id }) else { return false }
        items[i].text = trimmed
        return true
    }

    /// `index` is the position in the destination's active list once the moved item is taken out.
    /// Past the end means the bottom.
    public mutating func move(_ id: UUID, to q: Quadrant, at index: Int) {
        guard let from = items.firstIndex(where: { $0.id == id }) else { return }
        var item = items.remove(at: from)
        item.quadrant = q
        let destination = active(in: q)
        if index >= 0, index < destination.count,
           let before = items.firstIndex(where: { $0.id == destination[index].id }) {
            items.insert(item, at: before)
        } else if index < 0, let first = destination.first,
                  let before = items.firstIndex(where: { $0.id == first.id }) {
            items.insert(item, at: before)
        } else {
            items.append(item)
        }
    }

    /// Moves an item next to another one, taking on that item's quadrant.
    public mutating func move(_ id: UUID, beside target: UUID, after: Bool) {
        guard id != target, let from = items.firstIndex(where: { $0.id == id }),
              items.contains(where: { $0.id == target }) else { return }
        var item = items.remove(at: from)
        let index = items.firstIndex { $0.id == target }!
        item.quadrant = items[index].quadrant
        items.insert(item, at: after ? index + 1 : index)
    }

    public mutating func complete(_ id: UUID, now: Date = .now) {
        guard let i = items.firstIndex(where: { $0.id == id }), items[i].completedAt == nil else { return }
        items[i].completedAt = now
    }

    /// Puts a completed item back at the bottom of its quadrant.
    public mutating func restore(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }), items[i].completedAt != nil else { return }
        var item = items.remove(at: i)
        item.completedAt = nil
        items.append(item)
    }

    public mutating func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
    }
}
