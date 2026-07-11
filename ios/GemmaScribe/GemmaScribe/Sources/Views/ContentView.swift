import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var recorder = AudioRecorder()
    @StateObject private var modelStore = ModelStore()

    @State private var transcriptionService: TranscriptionService?
    @State private var isLoadingModel = false
    @State private var isTranscribing = false
    @State private var transcript = ""
    @State private var errorMessage: String?
    @State private var isImportingModel = false
    @State private var copied = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                modelStatusView

                Spacer()

                recordButton

                if recorder.isRecording {
                    Text(formattedElapsed)
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                if isTranscribing {
                    ProgressView("Transcribing on-device…")
                }

                Spacer()

                if !transcript.isEmpty {
                    transcriptView
                }
            }
            .padding()
            .navigationTitle("GemmaScribe")
            .task(id: modelStore.modelURL) {
                await loadModelIfNeeded()
            }
            .alert("Something went wrong", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .fileImporter(isPresented: $isImportingModel, allowedContentTypes: [.item], onCompletion: handleModelImport)
        }
    }

    private var modelStatusView: some View {
        HStack {
            statusIcon
            Text(statusText)
                .font(.footnote)
            Spacer()
            Button(modelStore.isModelLoaded ? "Change" : "Import Model") {
                isImportingModel = true
            }
            .font(.footnote)
            .disabled(isLoadingModel)
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        if isLoadingModel {
            ProgressView()
        } else {
            Image(systemName: modelStore.isModelLoaded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(modelStore.isModelLoaded ? .green : .orange)
        }
    }

    private var statusText: String {
        if isLoadingModel { return "Loading Gemma model…" }
        return modelStore.isModelLoaded ? "Gemma model loaded" : "No model loaded"
    }

    private var recordButton: some View {
        Button(action: toggleRecording) {
            ZStack {
                Circle()
                    .fill(recorder.isRecording ? Color.red : Color.accentColor)
                    .frame(width: 96, height: 96)
                Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.white)
            }
        }
        .disabled(transcriptionService == nil || isTranscribing)
    }

    private var transcriptView: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                Text(transcript)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .frame(maxHeight: 200)

            Button {
                copyTranscript()
            } label: {
                Label(copied ? "Copied!" : "Copy to Clipboard", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var formattedElapsed: String {
        let total = Int(recorder.elapsedSeconds)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    private func toggleRecording() {
        if recorder.isRecording {
            guard let url = recorder.stopRecording() else { return }
            transcribe(audioURL: url)
        } else {
            transcript = ""
            recorder.startRecording()
        }
    }

    private func transcribe(audioURL: URL) {
        guard let service = transcriptionService else {
            errorMessage = "No Gemma model is loaded."
            return
        }
        isTranscribing = true
        Task {
            defer { isTranscribing = false }
            do {
                transcript = try await service.transcribe(audioFileURL: audioURL)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func copyTranscript() {
        UIPasteboard.general.string = transcript
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }

    private func loadModelIfNeeded() async {
        guard let url = modelStore.modelURL else {
            transcriptionService = nil
            return
        }
        isLoadingModel = true
        defer { isLoadingModel = false }
        do {
            let path = url.path
            let service = try await Task.detached(priority: .userInitiated) {
                try GemmaTranscriptionService(modelPath: path) as TranscriptionService
            }.value
            transcriptionService = service
        } catch {
            errorMessage = error.localizedDescription
            transcriptionService = nil
        }
    }

    private func handleModelImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                try modelStore.importModel(from: url)
            } catch {
                errorMessage = error.localizedDescription
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
}
