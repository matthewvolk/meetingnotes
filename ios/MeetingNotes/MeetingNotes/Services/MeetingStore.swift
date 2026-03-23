import Foundation
import SwiftData

@MainActor
@Observable
final class MeetingStore {
    private let apiClient = APIClient()

    /// Full processing pipeline: upload → transcribe → summarize
    func processMeeting(_ meeting: Meeting) async {
        meeting.status = "processing"

        guard let audioPath = meeting.audioLocalPath else {
            meeting.status = "error"
            return
        }

        let audioURL = URL(fileURLWithPath: audioPath)

        do {
            // 1. Upload audio
            let remote = try await apiClient.createMeeting(
                audioURL: audioURL,
                title: meeting.title,
                durationSec: meeting.durationSec
            )
            meeting.remoteId = remote.id

            // 2. Transcribe
            let transcription = try await apiClient.transcribe(meetingId: remote.id)
            meeting.transcriptText = transcription.transcript

            // 3. Summarize
            let summary = try await apiClient.summarize(meetingId: remote.id)
            meeting.summaryOverview = summary.overview
            meeting.summaryActionItems = summary.actionItems
            meeting.summaryKeyPoints = summary.keyPoints
            meeting.summaryRawMarkdown = summary.rawMarkdown
            meeting.status = "ready"
        } catch {
            print("Processing failed: \(error)")
            meeting.status = "error"
        }
    }

    /// Retry a failed meeting
    func retryProcessing(_ meeting: Meeting) async {
        await processMeeting(meeting)
    }

    /// Generate a share link
    func shareMeeting(_ meeting: Meeting) async throws -> String {
        guard let remoteId = meeting.remoteId else {
            throw MeetingStoreError.notUploaded
        }

        let response = try await apiClient.shareMeeting(id: remoteId)
        meeting.shareId = response.shareId
        meeting.shareUrl = response.shareUrl
        return response.shareUrl
    }
}

enum MeetingStoreError: LocalizedError {
    case notUploaded

    var errorDescription: String? {
        switch self {
        case .notUploaded:
            return "Meeting has not been uploaded to the server yet."
        }
    }
}
