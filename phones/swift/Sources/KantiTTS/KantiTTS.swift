import Foundation
import CKanti

/// Errors thrown by Kanti Tiny speech synthesis and playback.
public enum KantiError: Error, Equatable, LocalizedError, Sendable {
    /// Input text was empty or contained only whitespace.
    case emptyText
    /// The voice engine produced no audio for the input text.
    case synthesisFailed
    /// Audio hardware or AVAudioEngine failed to start or schedule playback.
    case audioEngineFailure(String)
    /// Playback or synthesis was cancelled before completion.
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .emptyText:
            return "Text must not be empty or whitespace."
        case .synthesisFailed:
            return "Kanti Tiny produced no speech for the input text."
        case .audioEngineFailure(let detail):
            return "Audio playback failed: \(detail)"
        case .cancelled:
            return "Speech playback was cancelled."
        }
    }
}

/// Audio session behavior for iOS/tvOS/watchOS/visionOS playback.
public enum KantiAudioSessionMode: Sendable {
    /// Uses `.playback` category so speech plays even when the hardware silent switch is on.
    case ignoreSilentSwitch
    /// Uses `.ambient` category so speech respects the hardware silent switch and mixes with other audio.
    case respectSilentSwitch
}

/// Kanti Tiny English text to speech engine (24 kHz mono 16-bit PCM).
///
/// All calls serialize behind a global engine lock (matching the static C core state)
/// and async methods run on a dedicated background serial queue so the UI thread is never blocked.
///
/// `speed` goes from 0.5 (half as fast) to 2 (twice as fast). The normal speed is 1.
/// Values beyond that range are held at its ends.
public final class Kanti: @unchecked Sendable {
    /// Output sample rate in Hz (24000).
    public static let sampleRate: Int = Int(CKANTI_SAMPLE_RATE)

    /// Default deterministic random seed (0x5EED1234).
    public static let defaultSeed: UInt32 = CKANTI_DEFAULT_SEED

    /// Shared engine instance.
    public static let shared = Kanti()

    /// Global lock protecting the C99 engine's static state across all Kanti instances.
    private static let engineLock = NSLock()
    private static var engineInitialized = false

    private let workerQueue = DispatchQueue(
        label: "com.kantiai.kanti.worker",
        qos: .userInitiated
    )
    private let player = KantiAudioPlayer()

    /// Controls iOS/tvOS/watchOS/visionOS silent-switch and audio focus behavior.
    public var audioSessionMode: KantiAudioSessionMode {
        get { player.sessionMode }
        set { player.sessionMode = newValue }
    }

    public init() {}

    /// Unpack voice tables once ahead of time so the first sentence does not wait.
    public func warmUp() {
        Self.engineLock.lock()
        Self.ensureInitializedLocked()
        Self.engineLock.unlock()
    }

    /// Synthesize 24 kHz mono 16-bit PCM samples synchronously.
    public func say(_ text: String, seed: UInt32 = Kanti.defaultSeed, speed: Float = 1) throws -> [Int16] {
        try validate(text)
        let effectiveSeed = seed == 0 ? Kanti.defaultSeed : seed

        final class Collector {
            var samples: [Int16] = []
        }
        let collector = Collector()
        collector.samples.reserveCapacity(16384)

        let total: Int32 = Self.engineLock.withLock {
            Self.ensureInitializedLocked()
            kt_speed(Kanti.held(speed))
            return text.withCString { cstr in
                let user = Unmanaged.passUnretained(collector).toOpaque()
                return ckanti_say(cstr, effectiveSeed, { pcm, count, userPtr in
                    guard let pcm, count > 0, let userPtr else { return }
                    let box = Unmanaged<Collector>.fromOpaque(userPtr).takeUnretainedValue()
                    let buf = UnsafeBufferPointer(start: pcm, count: Int(count))
                    box.samples.append(contentsOf: buf)
                }, user)
            }
        }

        guard total > 0, !collector.samples.isEmpty else {
            throw KantiError.synthesisFailed
        }
        return collector.samples
    }

    /// Synthesize 24 kHz mono 16-bit PCM samples off the UI thread.
    public func say(_ text: String, seed: UInt32 = Kanti.defaultSeed, speed: Float = 1) async throws -> [Int16] {
        try validate(text)
        return try await withCheckedThrowingContinuation { continuation in
            workerQueue.async {
                do {
                    let samples = try self.say(text, seed: seed, speed: speed)
                    continuation.resume(returning: samples)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Synthesize a complete 24 kHz mono 16-bit WAV file in memory.
    public func sayWav(_ text: String, seed: UInt32 = Kanti.defaultSeed, speed: Float = 1) throws -> Data {
        let pcm = try say(text, seed: seed, speed: speed)
        return Kanti.encodeWav(pcm: pcm)
    }

    /// Synthesize a complete 24 kHz mono 16-bit WAV file off the UI thread.
    public func sayWav(_ text: String, seed: UInt32 = Kanti.defaultSeed, speed: Float = 1) async throws -> Data {
        let pcm = try await say(text, seed: seed, speed: speed)
        return Kanti.encodeWav(pcm: pcm)
    }

    /// Stream 192-sample (8 ms) chunks synchronously via a callback.
    @discardableResult
    public func stream(
        _ text: String,
        seed: UInt32 = Kanti.defaultSeed,
        speed: Float = 1,
        onSamples: ([Int16]) -> Void
    ) throws -> Int {
        try validate(text)
        let effectiveSeed = seed == 0 ? Kanti.defaultSeed : seed

        return try withoutActuallyEscaping(onSamples) { escapingCallback in
            final class CallbackBox {
                let callback: ([Int16]) -> Void
                init(_ callback: @escaping ([Int16]) -> Void) {
                    self.callback = callback
                }
            }
            let box = CallbackBox(escapingCallback)
            let total: Int32 = Self.engineLock.withLock {
                Self.ensureInitializedLocked()
                kt_speed(Kanti.held(speed))
                return text.withCString { cstr in
                    let user = Unmanaged.passUnretained(box).toOpaque()
                    return ckanti_say(cstr, effectiveSeed, { pcm, count, userPtr in
                        guard let pcm, count > 0, let userPtr else { return }
                        let holder = Unmanaged<CallbackBox>.fromOpaque(userPtr).takeUnretainedValue()
                        let chunk = Array(UnsafeBufferPointer(start: pcm, count: Int(count)))
                        holder.callback(chunk)
                    }, user)
                }
            }
            guard total > 0 else {
                throw KantiError.synthesisFailed
            }
            return Int(total)
        }
    }

    /// Stream 192-sample (8 ms) PCM chunks asynchronously off the UI thread.
    public func stream(
        _ text: String,
        seed: UInt32 = Kanti.defaultSeed,
        speed: Float = 1
    ) -> AsyncThrowingStream<[Int16], Error> {
        AsyncThrowingStream { continuation in
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                continuation.finish(throwing: KantiError.emptyText)
                return
            }

            let cancelled = AtomicFlag()
            continuation.onTermination = { _ in
                cancelled.set()
            }

            workerQueue.async {
                do {
                    try self.stream(text, seed: seed, speed: speed) { chunk in
                        if !cancelled.isSet {
                            continuation.yield(chunk)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    /// Synthesize off the UI thread and play speech through AVAudioEngine.
    public func speak(_ text: String, seed: UInt32 = Kanti.defaultSeed, speed: Float = 1) async throws {
        try validate(text)
        let pcmStream = stream(text, seed: seed, speed: speed)
        try await player.play(stream: pcmStream)
    }

    /// Render speech through AVAudioEngine offline manual rendering mode (no audio hardware required).
    public func renderOffline(_ text: String, seed: UInt32 = Kanti.defaultSeed, speed: Float = 1) async throws -> [Float] {
        try validate(text)
        let pcmStream = stream(text, seed: seed, speed: speed)
        return try await player.renderOffline(stream: pcmStream)
    }

    /// Stop any active audio playback immediately.
    public func stop() {
        player.stop()
    }

    // MARK: - Static Convenience API

    public static func warmUp() {
        shared.warmUp()
    }

    public static func say(_ text: String, seed: UInt32 = defaultSeed, speed: Float = 1) throws -> [Int16] {
        try shared.say(text, seed: seed, speed: speed)
    }

    public static func say(_ text: String, seed: UInt32 = defaultSeed, speed: Float = 1) async throws -> [Int16] {
        try await shared.say(text, seed: seed, speed: speed)
    }

    public static func sayWav(_ text: String, seed: UInt32 = defaultSeed, speed: Float = 1) throws -> Data {
        try shared.sayWav(text, seed: seed, speed: speed)
    }

    public static func sayWav(_ text: String, seed: UInt32 = defaultSeed, speed: Float = 1) async throws -> Data {
        try await shared.sayWav(text, seed: seed, speed: speed)
    }

    @discardableResult
    public static func stream(
        _ text: String,
        seed: UInt32 = defaultSeed,
        speed: Float = 1,
        onSamples: ([Int16]) -> Void
    ) throws -> Int {
        try shared.stream(text, seed: seed, speed: speed, onSamples: onSamples)
    }

    public static func stream(
        _ text: String,
        seed: UInt32 = defaultSeed,
        speed: Float = 1
    ) -> AsyncThrowingStream<[Int16], Error> {
        shared.stream(text, seed: seed, speed: speed)
    }

    public static func speak(_ text: String, seed: UInt32 = defaultSeed, speed: Float = 1) async throws {
        try await shared.speak(text, seed: seed, speed: speed)
    }

    public static func renderOffline(_ text: String, seed: UInt32 = defaultSeed, speed: Float = 1) async throws -> [Float] {
        try await shared.renderOffline(text, seed: seed, speed: speed)
    }

    public static func stop() {
        shared.stop()
    }

    /// Encode 24 kHz mono 16-bit PCM samples into a standard little-endian WAV Data buffer.
    public static func encodeWav(pcm: [Int16]) -> Data {
        let dataBytes = UInt32(pcm.count * 2)
        var data = Data(capacity: 44 + Int(dataBytes))

        func appendLE16(_ value: UInt16) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        func appendLE32(_ value: UInt32) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        data.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // RIFF
        appendLE32(36 + dataBytes)
        data.append(contentsOf: [0x57, 0x41, 0x56, 0x45, 0x66, 0x6D, 0x74, 0x20]) // WAVEfmt
        appendLE32(16)
        appendLE16(1) // PCM
        appendLE16(1) // mono
        appendLE32(UInt32(sampleRate))
        appendLE32(UInt32(sampleRate * 2))
        appendLE16(2) // block align
        appendLE16(16) // bits per sample
        data.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // data
        appendLE32(dataBytes)

        for sample in pcm {
            appendLE16(UInt16(bitPattern: sample))
        }
        return data
    }

    // MARK: - Private

    private static func ensureInitializedLocked() {
        if !engineInitialized {
            kt_init()
            engineInitialized = true
        }
    }

    // The engine holds everything above 2 at 2, but reads 0 and below as 1.
    private static func held(_ speed: Float) -> Float { speed < 0.5 ? 0.5 : speed }

    private func validate(_ text: String) throws {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw KantiError.emptyText
        }
    }
}

private final class AtomicFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false

    var isSet: Bool {
        lock.withLock { value }
    }

    func set() {
        lock.withLock { value = true }
    }
}

private extension NSLock {
    func withLock<T>(_ body: () throws -> T) rethrows -> T {
        lock()
        defer { unlock() }
        return try body()
    }
}
