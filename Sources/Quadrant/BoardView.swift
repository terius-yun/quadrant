import SwiftUI
import QuadrantCore

/// The main window: the 2 × 2 matrix.
struct BoardView: View {
    @Environment(AppStore.self) private var store
    @State private var showCompleted = false
    @State private var dismissedSetAsideNotice = false

    private let rowHeaderWidth: CGFloat = 150
    private let columnHeaderHeight: CGFloat = 44

    var body: some View {
        VStack(spacing: 0) {
            if let notice = dataNotice {
                DataNoticeBar(notice: notice) { dismissedSetAsideNotice = true }
                    .padding(.bottom, 8)
            }
            HStack(spacing: 0) {
                Color.clear.frame(width: rowHeaderWidth)
                columnHeader(Copy.highUrgency)
                columnHeader(Copy.lowUrgency)
            }
            .frame(height: columnHeaderHeight)

            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    rowHeader(Copy.highImportance)
                    rowHeader(Copy.lowImportance)
                }
                .frame(width: rowHeaderWidth)

                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        QuadrantCellView(quadrant: .tackleFirst)
                        QuadrantCellView(quadrant: .planAhead)
                    }
                    HStack(spacing: 0) {
                        QuadrantCellView(quadrant: .respondAsNeeded)
                        QuadrantCellView(quadrant: .doLater)
                    }
                }
                .overlay { GridLines().stroke(Palette.line.color, lineWidth: 1).allowsHitTesting(false) }
            }
        }
        .padding(.init(top: 12, leading: 16, bottom: 24, trailing: 28))
        .frame(minWidth: 760, minHeight: 520)
        .background(Palette.background.color)
        .preferredColorScheme(.light)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showCompleted = true
                } label: {
                    Label("Completed (\(store.board.completed.count))", systemImage: "checkmark.circle")
                        .labelStyle(.titleAndIcon)
                }
                .help("See and restore completed to-dos")
            }
            ToolbarItem(placement: .primaryAction) {
                SettingsLink { Label("Settings", systemImage: "gearshape") }
                    .help("Settings")
            }
        }
        .sheet(isPresented: $showCompleted) { CompletedView() }
        .sheet(isPresented: Binding(
            get: { !store.settings.didOnboard },
            set: { open in if !open { store.updateSettings { $0.didOnboard = true } } })) {
            OnboardingView()
        }
    }

    /// Problems with the saved data are shown right on the board: a to-do list that silently
    /// stops saving, or silently starts empty, is the worst thing this app could do.
    private var dataNotice: DataNotice? {
        if store.loadOutcome == .unreadable {
            return DataNotice(
                text: L("The saved data file could not be read. Saving has stopped so that file is not overwritten. Changes you make now will be lost when the app quits."),
                reveal: StateFile(directory: StateFile.defaultDirectory).fileURL, canDismiss: false)
        }
        if let error = store.lastSaveError {
            return DataNotice(text: L("Could not save your to-dos: \(error) Changes you just made may be lost when the app quits."),
                              reveal: nil, canDismiss: false)
        }
        if case .setAside(let url) = store.loadOutcome, !dismissedSetAsideNotice {
            return DataNotice(text: L("The previous data file could not be read, so it was set aside as \(url.lastPathComponent) and the board started empty."),
                              reveal: url, canDismiss: true)
        }
        return nil
    }

    private func columnHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(Palette.headerText.color)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func rowHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Palette.headerText.color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.trailing, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
    }
}

/// The outline of the grid plus the cross in the middle.
private struct GridLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

struct DataNotice {
    var text: String
    /// A file worth showing in Finder, if there is one.
    var reveal: URL?
    var canDismiss: Bool
}

/// A warning strip across the top of the board.
struct DataNoticeBar: View {
    let notice: DataNotice
    var onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(notice.text)
                .font(.callout)
                .foregroundStyle(Palette.itemText.color)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let url = notice.reveal {
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            }
            if notice.canDismiss {
                Button("Close", action: onDismiss)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(.sRGB, red: 1.0, green: 0.95, blue: 0.80, opacity: 1)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.orange.opacity(0.5), lineWidth: 1))
    }
}
