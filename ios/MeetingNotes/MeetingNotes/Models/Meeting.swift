import Foundation
import SwiftData

@Model
final class Meeting {
    var id: String
    var title: String
    var createdAt: Date
    var durationSec: Int
    var audioLocalPath: String?
    var transcriptText: String?
    var summaryOverview: String?
    var summaryActionItems: [String]
    var summaryKeyPoints: [String]
    var summaryRawMarkdown: String?
    var status: String // "recording", "recorded", "processing", "ready", "error"
    var shareId: String?
    var shareUrl: String?
    var remoteId: String? // ID on the backend

    init(
        title: String? = nil,
        durationSec: Int = 0,
        audioLocalPath: String? = nil
    ) {
        self.id = UUID().uuidString
        self.title = title ?? Self.defaultTitle()
        self.createdAt = Date()
        self.durationSec = durationSec
        self.audioLocalPath = audioLocalPath
        self.summaryActionItems = []
        self.summaryKeyPoints = []
        self.status = "recording"
    }

    private static func defaultTitle() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy h:mm a"
        return "Meeting — \(formatter.string(from: Date()))"
    }
}
