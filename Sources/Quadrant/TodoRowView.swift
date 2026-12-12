import SwiftUI
import QuadrantCore

/// One to-do: tick to complete, click the text to edit, drag to move.
struct TodoRowView: View {
    let item: TodoItem

    @Environment(AppStore.self) private var store
    @State private var isEditing = false
    @State private var draft = ""
    @State private var selection: TextSelection?
    @State private var isHovering = false
    @State private var rowHeight: CGFloat = 0
    /// Which edge a dragged to-do would land on, while one hovers over this row.
    @State private var dropEdge: VerticalEdge?
    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Button {
                store.complete(item.id)
            } label: {
                Image(systemName: isHovering ? "checkmark.circle" : "circle")
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.title(item.quadrant).color)
            }
            .buttonStyle(.plain)
            .help("Complete")

            if isEditing {
                TextField("", text: $draft, selection: $selection, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.itemText.color)
                    .focused($fieldFocused)
                    .onSubmit(commit)
                    .onExitCommand(perform: cancel)
                    .onChange(of: fieldFocused) { _, focused in
                        if !focused { commit() }
                    }
            } else {
                Text(item.text)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.itemText.color)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: beginEditing)
                    .help("Click to edit, drag to move")
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 6)
        .background(isHovering && !isEditing ? Color.white.opacity(0.45) : .clear, in: RoundedRectangle(cornerRadius: 5))
        .overlay(alignment: dropEdge == .bottom ? .bottom : .top) {
            if dropEdge != nil {
                Capsule().fill(Palette.title(item.quadrant).color).frame(height: 2)
            }
        }
        .onHover { isHovering = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowHeight = $0 }
        .onDrag { NSItemProvider(object: item.id.uuidString as NSString) }
        // Dropping on the top half of a row inserts above it, on the bottom half below it.
        .onDrop(of: [.plainText], delegate: TodoDropDelegate(
            onEnter: { dropEdge = edge(at: $0) },
            onMove: { if dropEdge != nil { dropEdge = edge(at: $0) } },
            onExit: { dropEdge = nil },
            onDrop: { id, point in store.move(id, beside: item.id, after: edge(at: point) == .bottom) }))
        .contextMenu {
            Button("Edit", action: beginEditing)
            Divider()
            ForEach(Quadrant.allCases.filter { $0 != item.quadrant }, id: \.self) { destination in
                Button("Move to \(destination.title)") { store.move(item.id, to: destination, at: .max) }
            }
            Divider()
            Button("Complete") { store.complete(item.id) }
            Button("Delete", role: .destructive) { store.delete(item.id) }
        }
    }

    private func edge(at point: CGPoint) -> VerticalEdge {
        point.y > rowHeight / 2 ? .bottom : .top
    }

    private func beginEditing() {
        draft = item.text
        isEditing = true
        fieldFocused = true
        // A field that gains focus selects all of its text, so the first keystroke would wipe the
        // to-do. Once it has taken focus, put the insertion point at the end instead.
        Task { @MainActor in
            selection = TextSelection(insertionPoint: draft.endIndex)
        }
    }

    /// Saves the edit. Clearing the text keeps the old wording rather than deleting the to-do.
    private func commit() {
        guard isEditing else { return }
        endEditing()
        store.updateText(item.id, draft)
    }

    private func cancel() {
        endEditing()
    }

    /// Leaves edit mode and drops the focus flag with it. Left set, the flag would make the next
    /// edit look as if it had already lost focus, and close it at once.
    private func endEditing() {
        isEditing = false
        fieldFocused = false
        selection = nil
    }
}
