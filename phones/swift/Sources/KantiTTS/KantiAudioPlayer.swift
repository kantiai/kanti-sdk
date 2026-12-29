import Foundation
import AVFoundation

/// Plays streamed 24 kHz mono 16-bit PCM audio using AVAudioEngine across
/// iOS, macOS, tvOS, watchOS, and visionOS without blocking the main thread.
final class KantiAudioPlayer: @unchecked Sendable {
    private let lock = NSLock()
    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var generation: UInt64 = 0
    private var _sessionMode: KantiAudioSessionMode = .ignoreSilentSwitch
    #if os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    private var interruptionObserver: NSObjectProtocol?
    #endif

    var sessionMode: KantiAudioSessionMode {
        get { lock.withLock { _sessionMode } }
        set { lock.withLock { _sessionMode = newValue } }
    }

    deinit {
        #if os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
        if let observer = interruptionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        #endif
    }

    static let pcmFormat: AVAudioFormat = {
        guard let fmt = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: Double(Kanti.sampleRate),
            channels: 1,
            interleaved: false
        ) else {
            fatalError("Failed to create 24 kHz mono AVAudioFormat")
        }
        return fmt
    }()

    /// Convert signed 16-bit mono PCM samples into a 24 kHz Float32 AVAudioPCMBuffer.
    static func makePCMBuffer(from samples: [Int16]) throws -> AVAudioPCMBuffer {
        let count = AVAudioFrameCount(samples.count)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: pcmFormat, frameCapacity: count),
              let channel = buffer.floatChannelData?[0] else {
            throw KantiError.audioEngineFailure("Could not allocate AVAudioPCMBuffer.")
        }
        buffer.frameLength = count
        let scale: Float = 1.0 / 32768.0
        for i in 0..<samples.count {
            channel[i] = Float(samples[i]) * scale
        }
        return buffer
    }

    func play(stream: AsyncThrowingStream<[Int16], Error>) async throws {
        let myGen = try prepareEngine()
        let group = DispatchGroup()
        var pending: [Int16] = []
        pending.reserveCapacity(1920)
        // Batch ~80 ms (1920 samples) per AVAudioPCMBuffer for smooth scheduling.
        let batchThreshold = 1920

        func flushPending() throws {
            guard !pending.isEmpty else { return }
            let buf = try Self.makePCMBuffer(from: pending)
            pending.removeAll(keepingCapacity: true)
            let node: AVAudioPlayerNode? = lock.withLock {
                guard generation == myGen else { return nil }
                return playerNode
            }
            guard let node else { throw KantiError.cancelled }
            group.enter()
            node.scheduleBuffer(buf, completionCallbackType: .dataPlayedBack) { _ in
                group.leave()
            }
            if !node.isPlaying {
                node.play()
            }
        }

        do {
            for try await chunk in stream {
                if Task.isCancelled || !isCurrent(myGen) {
                    stop()
                    throw KantiError.cancelled
                }
                pending.append(contentsOf: chunk)
                if pending.count >= batchThreshold {
                    try flushPending()
                }
            }
            if Task.isCancelled || !isCurrent(myGen) {
                stop()
                throw KantiError.cancelled
            }
            try flushPending()
        } catch {
            stop()
            throw error
        }

        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                group.notify(queue: DispatchQueue.global(qos: .userInitiated)) {
                    continuation.resume()
                }
            }
        } onCancel: {
            self.stop()
        }

        deactivateSessionIfCurrent(myGen)
    }

    /// Render the streamed PCM through AVAudioEngine in offline manual rendering mode.
    func renderOffline(stream: AsyncThrowingStream<[Int16], Error>) async throws -> [Float] {
        var allSamples: [Int16] = []
        allSamples.reserveCapacity(16384)
        for try await chunk in stream {
            allSamples.append(contentsOf: chunk)
        }
        guard !allSamples.isEmpty else {
            throw KantiError.synthesisFailed
        }
        return try renderOfflineSync(samples: allSamples)
    }

    private func renderOfflineSync(samples allSamples: [Int16]) throws -> [Float] {
        let offlineEngine = AVAudioEngine()
        let offlineNode = AVAudioPlayerNode()
        offlineEngine.attach(offlineNode)
        offlineEngine.connect(offlineNode, to: offlineEngine.mainMixerNode, format: Self.pcmFormat)

        let maxFrames: AVAudioFrameCount = 4096
        do {
            try offlineEngine.enableManualRenderingMode(
                .offline,
                format: Self.pcmFormat,
                maximumFrameCount: maxFrames
            )
            try offlineEngine.start()
        } catch {
            throw KantiError.audioEngineFailure(error.localizedDescription)
        }

        let inputBuf = try Self.makePCMBuffer(from: allSamples)
        offlineNode.scheduleBuffer(inputBuf, at: nil, options: [], completionHandler: nil)
        offlineNode.play()

        guard let renderBuf = AVAudioPCMBuffer(
            pcmFormat: offlineEngine.manualRenderingFormat,
            frameCapacity: maxFrames
        ) else {
            offlineEngine.stop()
            throw KantiError.audioEngineFailure("Could not allocate offline render buffer.")
        }

        var rendered: [Float] = []
        rendered.reserveCapacity(allSamples.count)
        let targetFrames = AVAudioFramePosition(allSamples.count)

        while offlineEngine.manualRenderingSampleTime < targetFrames {
            let remaining = targetFrames - offlineEngine.manualRenderingSampleTime
            let framesToRender = AVAudioFrameCount(min(Int64(maxFrames), remaining))
            let status = try offlineEngine.renderOffline(framesToRender, to: renderBuf)
            switch status {
            case .success:
                if let ptr = renderBuf.floatChannelData?[0] {
                    let count = Int(renderBuf.frameLength)
                    rendered.append(contentsOf: UnsafeBufferPointer(start: ptr, count: count))
                }
            case .insufficientDataFromInputNode:
                break
            case .cannotDoInCurrentContext:
                continue
            case .error:
                offlineEngine.stop()
                throw KantiError.audioEngineFailure("AVAudioEngine offline render returned .error.")
            @unknown default:
                offlineEngine.stop()
                throw KantiError.audioEngineFailure("AVAudioEngine offline render returned unknown status.")
            }
        }

        offlineNode.stop()
        offlineEngine.stop()
        return rendered
    }

    func stop() {
        lock.lock()
        generation &+= 1
        let node = playerNode
        let eng = engine
        lock.unlock()

        node?.stop()
        node?.reset()
        if let eng, eng.isRunning {
            eng.pause()
        }
        deactivateAudioSession()
    }

    private func isCurrent(_ gen: UInt64) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return generation == gen
    }

    private func deactivateSessionIfCurrent(_ gen: UInt64) {
        let shouldDeactivate = lock.withLock { generation == gen }
        if shouldDeactivate {
            deactivateAudioSession()
        }
    }

    private func deactivateAudioSession() {
        #if os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        #endif
    }

    private func prepareEngine() throws -> UInt64 {
        let mode = sessionMode
        #if os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
        do {
            let session = AVAudioSession.sharedInstance()
            switch mode {
            case .ignoreSilentSwitch:
                try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            case .respectSilentSwitch:
                try session.setCategory(.ambient, mode: .spokenAudio, options: [.mixWithOthers])
            }
            try session.setActive(true)
            installInterruptionObserverIfNeeded()
        } catch {
            throw KantiError.audioEngineFailure(error.localizedDescription)
        }
        #else
        _ = mode
        #endif

        lock.lock()
        defer { lock.unlock() }

        generation &+= 1
        let currentGen = generation

        let eng: AVAudioEngine
        let node: AVAudioPlayerNode
        if let existingEngine = engine, let existingNode = playerNode {
            eng = existingEngine
            node = existingNode
            node.stop()
            node.reset()
        } else {
            eng = AVAudioEngine()
            node = AVAudioPlayerNode()
            eng.attach(node)
            eng.connect(node, to: eng.mainMixerNode, format: Self.pcmFormat)
            engine = eng
            playerNode = node
        }

        if !eng.isRunning {
            do {
                try eng.start()
            } catch {
                throw KantiError.audioEngineFailure(error.localizedDescription)
            }
        }
        return currentGen
    }

    #if os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    private func installInterruptionObserverIfNeeded() {
        let needsInstall = lock.withLock { interruptionObserver == nil }
        guard needsInstall else { return }
        let observer = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: nil
        ) { [weak self] note in
            guard let userInfo = note.userInfo,
                  let typeRaw = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeRaw) else {
                return
            }
            if type == .began {
                self?.stop()
            }
        }
        lock.withLock {
            if interruptionObserver == nil {
                interruptionObserver = observer
            } else {
                NotificationCenter.default.removeObserver(observer)
            }
        }
    }
    #endif
}

private extension NSLock {
    func withLock<T>(_ body: () throws -> T) rethrows -> T {
        lock()
        defer { unlock() }
        return try body()
    }
}
