# Migrating to 4.0

Move from SpeechKit 3.x to the current provider models.

SpeechKit 4.0 is a major release because it removes the Mistral `voxtral-mini-transcribe-realtime-2602` model and Mistral realtime native tokens, and because new public enum cases break exhaustive switches. Credentials, errors, and the facade API are otherwise unchanged from 3.x.

1. Replace `MistralRealtimeModelID.voxtralMiniTranscribeRealtime2602` with `.voxtralMiniTranscribeRealtime3`, and remove its arm from exhaustive switches. Mistral retires the 2602 model on April 30, 2027.
2. Mistral realtime no longer accepts `.vendorToken`; it fails with `unsupportedAuthentication` before the resolver runs. Use ``SpeechRelay`` or an API key held by your own proxy. Relay users on `.vendorTokensWhenAvailable` are proxied for Mistral with no code change.
3. Add the new cases to exhaustive switches, or add a `default` arm: `FishAudioRealtimeError.modelMismatch(requested:served:)`, `FishAudioFileTranscriptionModelID.transcribe2Pro`, `GrokModelID.voiceTranscribe2`, `GeminiFileTranscriptionModelID.transcribe1`, `GeminiRealtimeModelID.transcribeLive1`, `AquaModelID.avalon2`, `CohereModelID.transcribe2`, and `CohereModelID.transcribe2Nano`.
4. Default models changed. Aqua uses `avalon-2`, Cohere `cohere-transcribe-2.0-nano`, Fish Audio `transcribe-2-pro` and `transcribe-stream-2`, Gemini `gemini-transcribe-1` and `gemini-transcribe-live-1`, and Grok `grok-voice-transcribe-2.0`. Pass a model explicitly to keep a previous default, for example `.transcribe1Pro` for Fish Audio files or `.transcribe032026` for Cohere.
5. Replace deprecated model IDs to clear warnings: `AquaModelID.avalonV15`, `GeminiFileTranscriptionModelID.transcribe35`, `GeminiRealtimeModelID.transcribeLive35`, `GrokModelID.stt`, and `ElevenLabsModelID.scribeV1`. This matters if you build with warnings as errors.

OpenAI shuts down `gpt-realtime` on January 20, 2027; SpeechKit does not send that ID, so no change is needed. OpenAI shuts down `whisper-1`, `gpt-4o-transcribe`, `gpt-4o-mini-transcribe`, and `gpt-4o-transcribe-diarize` on February 26, 2027; move to `gpt-live-transcribe` or `gpt-transcribe` before then.

For changes from 2.x, see <doc:MigratingTo3>.
