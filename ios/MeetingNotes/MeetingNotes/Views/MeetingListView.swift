import SwiftUI
import SwiftData

struct MeetingListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Meeting.createdAt, order: .reverse) private var meetings: [Meeting]
    @State private var showRecording = false

    var body: some View {
        NavigationStack {
            Group {
                if meetings.isEmpty {
                    ContentUnavailableView(
                        "No Meetings Yet",
                        systemImage: "mic.badge.plus",
                        description: Text("Tap the button below to record your first meeting.")
                    )
                } else {
                    List {
                        ForEach(meetings, id: \.id) { meeting in
                            NavigationLink(value: meeting) {
                                MeetingRow(meeting: meeting)
                            }
                        }
                        .onDelete(perform: deleteMeetings)
                    }
                }
            }
            .navigationTitle("Meetings")
            .navigationDestination(for: Meeting.self) { meeting in
                MeetingDetailView(meeting: meeting)
            }
            .overlay(alignment: .bottom) {
                Button {
                    showRecording = true
                } label: {
                    Label("Start New Meeting", systemImage: "mic.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.red, in: RoundedRectangle(cornerRadius: 16))
                }
                .padding()
            }
            .fullScreenCover(isPresented: $showRecording) {
                RecordingView()
            }
        }
    }

    private func deleteMeetings(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(meetings[index])
        }
    }
}

private struct MeetingRow: View {
    let meeting: Meeting

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(meeting.title)
                .font(.headline)
                .lineLimit(1)

            HStack {
                Text(meeting.createdAt, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("·")
                    .foregroundStyle(.secondary)

                Text(formatDuration(meeting.durationSec))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                StatusBadge(status: meeting.status)
            }
        }
        .padding(.vertical, 4)
    }

    private func formatDuration(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

private struct StatusBadge: View {
    let status: String

    var body: some View {
        Text(label)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var label: String {
        switch status {
        case "recording": "Recording"
        case "recorded", "processing": "Processing"
        case "ready": "Ready"
        case "error": "Error"
        default: status.capitalized
        }
    }

    private var color: Color {
        switch status {
        case "recording": .red
        case "recorded", "processing": .orange
        case "ready": .green
        case "error": .red
        default: .gray
        }
    }
}
