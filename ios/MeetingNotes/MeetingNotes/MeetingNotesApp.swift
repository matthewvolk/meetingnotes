import SwiftUI
import SwiftData

@main
struct MeetingNotesApp: App {
    var body: some Scene {
        WindowGroup {
            MeetingListView()
        }
        .modelContainer(for: Meeting.self)
    }
}
