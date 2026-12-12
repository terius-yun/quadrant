import SwiftUI
import QuadrantCore

/// Finished to-dos, newest first, with a way to bring one back.
struct CompletedView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let completed = store.board.completed
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Completed").font(.title3.weight(.semibold))
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(16)

            Divider()

            if completed.isEmpty {
                Text("No completed to-dos")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(completed) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.text).fixedSize(horizontal: false, vertical: true)
                            HStack(spacing: 6) {
                                Text(item.quadrant.title).foregroundStyle(Palette.title(item.quadrant).color)
                                if let date = item.completedAt {
                                    Text(date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
                                }
                            }
                            .font(.caption)
                        }
                        Spacer(minLength: 12)
                        Button("Restore") { store.restore(item.id) }
                            .help("Restores it to \(item.quadrant.title)")
                        Button(role: .destructive) {
                            store.delete(item.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .help("Delete permanently")
                    }
                    .padding(.vertical, 3)
                }
            }
        }
        .frame(width: 520, height: 420)
    }
}
