import AppIntents
import QuadrantModel
import SwiftUI
import WidgetKit

@main
struct QuadrantWidgets: WidgetBundle {
    var body: some Widget {
        BoardWidget()
        CellWidget()
    }
}

struct BoardWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QuadrantBoard", provider: BoardProvider()) { entry in
            BoardWidgetView(entry: entry)
        }
        .configurationDisplayName("Quadrant Board")
        .description("See the to-dos of all four areas at once.")
        .supportedFamilies([.systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}

struct CellWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "QuadrantCell", intent: SelectQuadrantIntent.self, provider: CellProvider()) { entry in
            CellWidgetView(entry: entry)
        }
        .configurationDisplayName("Quadrant Area")
        .description("See the to-dos of one area. Pick the area in Edit Widget.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

/// The quadrant choice offered when the widget is edited.
enum QuadrantChoice: String, AppEnum {
    case tackleFirst, planAhead, respondAsNeeded, doLater

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Area"
    static var caseDisplayRepresentations: [QuadrantChoice: DisplayRepresentation] = [
        .tackleFirst: "Tackle First",
        .planAhead: "Plan Ahead",
        .respondAsNeeded: "Respond as Needed",
        .doLater: "Do Later",
    ]

    var quadrant: Quadrant { Quadrant(rawValue: rawValue) ?? .tackleFirst }
}

struct SelectQuadrantIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Choose Area"

    @Parameter(title: "Area", default: .tackleFirst)
    var quadrant: QuadrantChoice
}

struct CellProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> BoardEntry { WidgetData.sample() }

    func snapshot(for configuration: SelectQuadrantIntent, in context: Context) async -> BoardEntry {
        let entry = WidgetData.entry(quadrant: configuration.quadrant.quadrant)
        return context.isPreview ? WidgetData.preview(entry) : entry
    }

    func timeline(for configuration: SelectQuadrantIntent, in context: Context) async -> Timeline<BoardEntry> {
        Timeline(entries: [WidgetData.entry(quadrant: configuration.quadrant.quadrant)], policy: WidgetData.refreshPolicy)
    }
}
