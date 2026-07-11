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

/// Wraps the on-device Gemma 3n model via MediaPipe's LLM Inference API.
///
/// NOTE: Audio-modality support in MediaPipe's iOS GenAI SDK (MediaPipeTasksGenAI)
/// is new and evolving faster than its Android counterpart. Once `pod install`
/// pulls the real SDK, verify `LlmInference.Session`'s audio APIs (`addAudio`,
/// `generateResponse`) against that pod version's headers/docs - method names or
/// signatures may have shifted since this was written.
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
