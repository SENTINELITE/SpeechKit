@preconcurrency import AVFoundation
import Foundation

#if !os(watchOS)
import Speech

/// On-device realtime transcription for audio captured by the caller.
///
/// Create one instance per recording or audio stream. SpeechKit configures the
/// analyzer using the requested locale, model retention, and contextual strings.
@available(iOS 26.0, macOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
public struct AppleSpeechInputStream: Sendable {
    /// The PCM format to use for each analyzer input buffer.
    public let audioFormat: AVAudioFormat

    private let analyzer: SpeechAnalyzer
    private let transcriber: SpeechTranscriber
    private let locale: Locale

    /// Prepares the analyzer and any required speech model assets.
    public init(configuration: AppleSpeechConfiguration = .init()) async throws {
        let resolved = try await AppleSpeechSupport.makeRealtimeTranscriber(configuration: configuration)
        let modules: [any SpeechModule] = [resolved.transcriber]
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: modules) else {
            throw SpeechAudioCaptureError.audioEngineError(.requestFailed)
        }
        let analyzer = SpeechAnalyzer(
            modules: modules,
            options: AppleSpeechSupport.analyzerOptions(from: configuration.modelRetention)
        )
        try await analyzer.setContext(AppleSpeechSupport.analysisContext(from: configuration))
        try await analyzer.prepareToAnalyze(in: format)
        self.analyzer = analyzer
        audioFormat = format
        transcriber = resolved.transcriber
        locale = resolved.locale
    }

    /// Analyzes one stream of buffers and delivers partial and final results.
    ///
    /// Finish the input continuation to flush pending results. To preserve
    /// offsets on an existing recording timeline, supply each buffer's start
    /// time relative to that timeline.
    ///
    /// - Parameters:
    ///   - input: A stream of analyzer inputs in ``audioFormat``.
    ///   - onResult: Receives results in delivery order. Calls are awaited.
    public func transcribe(
        _ input: AsyncStream<AnalyzerInput>,
        onResult: @escaping @Sendable (SpeechTranscriptEntry) async -> Void
    ) async throws {
        try await withTaskCancellationHandler {
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask {
                    _ = try await analyzer.analyzeSequence(input)
                    try await analyzer.finalizeAndFinishThroughEndOfInput()
                }
                group.addTask {
                    for try await result in transcriber.results {
                        if let entry = AppleSpeechSupport.makeEntry(from: result, locale: locale) {
                            await onResult(entry)
                        }
                    }
                }
                do {
                    for try await _ in group {}
                    try Task.checkCancellation()
                } catch {
                    group.cancelAll()
                    await analyzer.cancelAndFinishNow()
                    throw error
                }
            }
        } onCancel: {
            Task { await analyzer.cancelAndFinishNow() }
        }
    }
}
#endif
