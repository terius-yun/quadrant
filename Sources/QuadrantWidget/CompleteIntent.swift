import AppIntents
import AppKit
import QuadrantModel

/// The ○ beside an item. The widget cannot write the data file, so the app is told to do it.
struct CompleteIntent: AppIntent {
    static var title: LocalizedStringResource = "Complete To-Do"
    static var isDiscoverable = false

    @Parameter(title: "To-Do")
    var id: String

    init() {}
    init(id: UUID) { self.id = id.uuidString }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: id) else { return .result() }
        let running = !NSRunningApplication.runningApplications(withBundleIdentifier: "app.quadrant.Quadrant").isEmpty
        if running {
            DistributedNotificationCenter.default().postNotificationName(
                Notification.Name(WidgetLink.completeNotification), object: uuid.uuidString,
                userInfo: nil, deliverImmediately: true)
        } else {
            // Nobody is listening: start the app with the same request.
            NSWorkspace.shared.open(WidgetLink.complete(uuid).url)
        }
        return .result()
    }
}
