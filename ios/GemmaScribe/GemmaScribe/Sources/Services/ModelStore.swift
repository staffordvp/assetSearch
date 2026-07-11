import Foundation
import Combine

/// Persists the on-device Gemma model file across launches.
///
/// Gemma model weights (here, Gemma 4 E2B) are large (multi-GB) and licensed
/// under Google's Gemma Terms of Use, so they can't be bundled in the app or
/// committed to source control. Instead the user downloads the `.task` file
/// themselves and imports it here; it's copied into the app's Documents
/// directory.
@MainActor
final class ModelStore: ObservableObject {
    @Published private(set) var modelURL: URL?

    private let defaultsKey = "gemma-model-filename"

    init() {
        if let name = UserDefaults.standard.string(forKey: defaultsKey) {
            let url = Self.modelsDirectory.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: url.path) {
                modelURL = url
            }
        }
    }

    var isModelLoaded: Bool { modelURL != nil }

    func importModel(from sourceURL: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: Self.modelsDirectory, withIntermediateDirectories: true)

        let destination = Self.modelsDirectory.appendingPathComponent(sourceURL.lastPathComponent)
        if fm.fileExists(atPath: destination.path) {
            try fm.removeItem(at: destination)
        }

        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }
        try fm.copyItem(at: sourceURL, to: destination)

        UserDefaults.standard.set(destination.lastPathComponent, forKey: defaultsKey)
        modelURL = destination
    }

    private static var modelsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("GemmaModel", isDirectory: true)
    }
}
