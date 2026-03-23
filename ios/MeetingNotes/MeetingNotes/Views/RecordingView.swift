import SwiftUI
import SwiftData

struct RecordingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var recorder = RecordingService()
    @State private var store = MeetingStore()
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 40) {
                Spacer()

                // Elapsed time
                Text(formatTime(recorder.elapsedSeconds))
                    .font(.system(size: 64, weight: .light, design: .monospaced))
                    .contentTransition(.numericText())

                // Pulsing recording indicator
                if recorder.isRecording {
                    Circle()
                        .fill(.red)
                        .frame(width: 16, height: 16)
                        .modifier(PulseModifier())
                }

                Spacer()

                // Stop button
                if recorder.isRecording {
                    Button {
                        stopAndProcess()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(.red.opacity(0.15))
                                .frame(width: 80, height: 80)
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.red)
                                .frame(width: 32, height: 32)
                        }
                    }
                }

                Spacer()
            }
            .navigationTitle("Recording")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        _ = recorder.stopRecording()
                        dismiss()
                    }
                }
            }
            .alert("Microphone Access Required", isPresented: $permissionDenied) {
                Button("OK") { dismiss() }
            } message: {
                Text("Please enable microphone access in Settings to record meetings.")
            }
            .task {
                await startRecording()
            }
        }
    }

    private func startRecording() async {
        let granted = await RecordingService.requestPermission()
        guard granted else {
            permissionDenied = true
            return
        }

        #if targetEnvironment(simulator)
        recorder.startSimulatedRecording()
        #else
        do {
            try recorder.startRecording()
        } catch {
            print("Failed to start recording: \(error)")
            dismiss()
        }
        #endif
    }

    private func stopAndProcess() {
        let audioURL: URL?

        #if targetEnvironment(simulator)
        audioURL = RecordingService.simulatorTestAudioURL
        #else
        audioURL = recorder.stopRecording()
        #endif

        let meeting = Meeting(
            durationSec: recorder.elapsedSeconds,
            audioLocalPath: audioURL?.path
        )
        meeting.status = "recorded"
        modelContext.insert(meeting)

        // Kick off processing in background
        Task {
            await store.processMeeting(meeting)
        }

        dismiss()
    }

    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

private struct PulseModifier: ViewModifier {
    @State private var animate = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(animate ? 1.3 : 1.0)
            .opacity(animate ? 0.5 : 1.0)
            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: animate)
            .onAppear { animate = true }
    }
}
