import Foundation
import MediaPipeTasksGenAI

enum TranscriptionError: LocalizedError {
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .underlying(let error):
            return error.localizedDescription
        }
    }
}

protocol TranscriptionService {
    func transcribe(audioFileURL: URL) async throws -> String
}

/// Wraps the on-device Gemma 4 E2B model via MediaPipe's LLM Inference API.
///
/// NOTE: this targets Gemma 4 E2B, but the audio-input mechanics here were
/// carried over from Gemma 3n's documented pattern (this codebase predates
/// Gemma 4 in its author's training data) - confirm Gemma 4 E2B's audio
/// modality actually works the same way through `LlmInference.Session`.
/// Audio-modality support in MediaPipe's iOS GenAI SDK (MediaPipeTasksGenAI)
/// is newer and less proven than its Android counterpart in general. Once
/// `pod install` pulls the real SDK, verify `LlmInference.Session`'s audio
/// APIs (`addAudio`, `generateResponse`) against that pod version's
/// headers/docs - method names or signatures may have shifted since this
/// was written, and Gemma 4 E2B may need different options entirely.
final class GemmaTranscriptionService: TranscriptionService {
    private let llmInference: LlmInference

    init(modelPath: String) throws {
        let options = LlmInference.Options(modelPath: modelPath)
        options.maxTokens = 512
        do {
            self.llmInference = try LlmInference(options: options)
        } catch {
            throw TranscriptionError.underlying(error)
        }
    }

    func transcribe(audioFileURL: URL) async throws -> String {
        do {
            let session = try LlmInference.Session(llmInference: llmInference, options: LlmInference.Session.Options())
            try session.addAudio(fileURL: audioFileURL)
            try session.addQueryChunk(inputText: "Transcribe this audio verbatim. Return only the transcript, no commentary.")
            let response = try await session.generateResponse()
            return response.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            throw TranscriptionError.underlying(error)
        }
    }
}
