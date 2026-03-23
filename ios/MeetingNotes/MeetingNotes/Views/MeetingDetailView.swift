import SwiftUI
import AVFoundation

struct MeetingDetailView: View {
    @Bindable var meeting: Meeting
    @State private var store = MeetingStore()
    @State private var player: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var shareURL: String?
    @State private var showShareSheet = false
    @State private var isSharing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Editable title
                TextField("Meeting Title", text: $meeting.title)
                    .font(.title2.bold())

                // Date + duration
                HStack {
                    Label(meeting.createdAt.formatted(date: .long, time: .shortened), systemImage: "calendar")
                    Spacer()
                    Label(formatDuration(meeting.durationSec), systemImage: "clock")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                // Audio playback
                if let path = meeting.audioLocalPath, FileManager.default.fileExists(atPath: path) {
                    audioPlayerSection(path: path)
                }

                // Status-dependent content
                switch meeting.status {
                case "processing", "recorded":
                    processingSection
                case "error":
                    errorSection
                case "ready":
                    summarySection
                default:
                    EmptyView()
                }
            }
            .padding()
        }
        .navigationTitle("Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if meeting.status == "ready" {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await share() }
                    } label: {
                        if isSharing {
                            ProgressView()
                        } else {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                    .disabled(isSharing)
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = shareURL {
                ShareSheet(items: [URL(string: url)!])
            }
        }
    }

    // MARK: - Sections

    private var processingSection: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text("Processing your meeting...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private var errorSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.red)
            Text("Something went wrong")
                .font(.headline)
            Button("Retry") {
                Task { await store.retryProcessing(meeting) }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    @ViewBuilder
    private var summarySection: some View {
        // Overview
        if let overview = meeting.summaryOverview, !overview.isEmpty {
            SectionCard(title: "Overview") {
                Text(overview)
            }
        }

        // Action Items
        if !meeting.summaryActionItems.isEmpty {
            SectionCard(title: "Action Items") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(meeting.summaryActionItems, id: \.self) { item in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "circle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 3)
                            Text(item)
                        }
                    }
                }
            }
        }

        // Key Points
        if !meeting.summaryKeyPoints.isEmpty {
            SectionCard(title: "Key Points") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(meeting.summaryKeyPoints, id: \.self) { point in
                        HStack(alignment: .top, spacing: 8) {
                            Text("•")
                                .foregroundStyle(.secondary)
                            Text(point)
                        }
                    }
                }
            }
        }

        // Transcript
        if let transcript = meeting.transcriptText, !transcript.isEmpty {
            DisclosureGroup("Transcript") {
                Text(transcript)
                    .font(.body)
                    .padding(.top, 8)
            }
            .padding()
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary))
        }
    }

    private func audioPlayerSection(path: String) -> some View {
        HStack {
            Button {
                togglePlayback(path: path)
            } label: {
                Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.title)
            }
            Text(isPlaying ? "Playing..." : "Play recording")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Actions

    private func togglePlayback(path: String) {
        if isPlaying {
            player?.stop()
            isPlaying = false
        } else {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback)
                player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
                player?.play()
                isPlaying = true
            } catch {
                print("Playback failed: \(error)")
            }
        }
    }

    private func share() async {
        isSharing = true
        defer { isSharing = false }
        do {
            let url = try await store.shareMeeting(meeting)
            shareURL = url
            showShareSheet = true
        } catch {
            print("Share failed: \(error)")
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

private struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary))
    }
}
