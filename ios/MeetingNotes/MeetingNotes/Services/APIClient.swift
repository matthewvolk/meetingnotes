import Foundation

struct APIClient {
    private let baseURL: URL

    init(baseURL: URL = Config.backendURL) {
        self.baseURL = baseURL
    }

    // MARK: - Upload audio + create meeting

    func createMeeting(audioURL: URL, title: String, durationSec: Int) async throws -> RemoteMeeting {
        let url = baseURL.appendingPathComponent("api/meetings")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let audioData = try Data(contentsOf: audioURL)
        var body = Data()
        body.appendMultipart(name: "title", value: title, boundary: boundary)
        body.appendMultipart(name: "duration", value: String(durationSec), boundary: boundary)
        body.appendMultipartFile(name: "audio", filename: "audio.m4a", mimeType: "audio/mp4", data: audioData, boundary: boundary)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(RemoteMeeting.self, from: data)
    }

    // MARK: - Transcribe

    func transcribe(meetingId: String) async throws -> TranscribeResponse {
        let url = baseURL.appendingPathComponent("api/meetings/\(meetingId)/transcribe")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(TranscribeResponse.self, from: data)
    }

    // MARK: - Summarize

    func summarize(meetingId: String) async throws -> SummarizeResponse {
        let url = baseURL.appendingPathComponent("api/meetings/\(meetingId)/summarize")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(SummarizeResponse.self, from: data)
    }

    // MARK: - Get meeting

    func getMeeting(id: String) async throws -> RemoteMeeting {
        let url = baseURL.appendingPathComponent("api/meetings/\(id)")
        let (data, _) = try await URLSession.shared.data(for: URLRequest(url: url))
        return try JSONDecoder().decode(RemoteMeeting.self, from: data)
    }

    // MARK: - Share

    func shareMeeting(id: String) async throws -> ShareResponse {
        let url = baseURL.appendingPathComponent("api/meetings/\(id)/share")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(ShareResponse.self, from: data)
    }
}

// MARK: - Response types

struct RemoteMeeting: Codable {
    let id: String
    let title: String
    let createdAt: String
    let durationSec: Int
    let audioKey: String?
    let transcriptText: String?
    let summaryOverview: String?
    let summaryActionItems: String?
    let summaryKeyPoints: String?
    let summaryRawMarkdown: String?
    let status: String
    let shareId: String?
    let aiModel: String?
    let aiTokenUsage: String?
}

struct TranscribeResponse: Codable {
    let transcript: String
}

struct SummarizeResponse: Codable {
    let overview: String
    let actionItems: [String]
    let keyPoints: [String]
    let rawMarkdown: String
}

struct ShareResponse: Codable {
    let shareId: String
    let shareUrl: String
}

// MARK: - Multipart helpers

private extension Data {
    mutating func appendMultipart(name: String, value: String, boundary: String) {
        append("--\(boundary)\r\n".data(using: .utf8)!)
        append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
        append("\(value)\r\n".data(using: .utf8)!)
    }

    mutating func appendMultipartFile(name: String, filename: String, mimeType: String, data: Data, boundary: String) {
        append("--\(boundary)\r\n".data(using: .utf8)!)
        append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        append(data)
        append("\r\n".data(using: .utf8)!)
    }
}
