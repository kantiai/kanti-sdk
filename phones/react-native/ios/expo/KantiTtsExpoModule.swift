import Foundation
import AVFoundation
#if canImport(ExpoModulesCore)
import ExpoModulesCore
#if canImport(KantiTts)
import KantiTts
#endif

public final class KantiTtsExpoModule: Module {
    private let queue = DispatchQueue(label: "com.kantiai.rn.kanti", qos: .userInitiated)
    private let lock = NSLock()
    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var generation: UInt64 = 0

    public func definition() -> ModuleDefinition {
        Name("KantiTts")
        Events("onKantiChunk")

        Constants([
            "sampleRate": 24000,
            "defaultSeed": 0x5EED1234
        ])

        AsyncFunction("warmUp") { (promise: Promise) in
            self.queue.async {
                KantiNativeBridge.warmUp()
                promise.resolve(nil)
            }
        }

        AsyncFunction("sayBase64") { (text: String, seed: Int, speed: Double, promise: Promise) in
            self.queue.async {
                do {
                    let data = try KantiNativeBridge.sayPcmData(text, seed: UInt32(bitPattern: Int32(truncatingIfNeeded: seed)), speed: Float(speed))
                    promise.resolve(data.base64EncodedString())
                } catch {
                    promise.reject("SYNTHESIS_FAILED", error.localizedDescription)
                }
            }
        }

        AsyncFunction("streamBase64") { (text: String, seed: Int, speed: Double, promise: Promise) in
            self.queue.async {
                var err: NSError?
                let total = KantiNativeBridge.streamPcm(
                    text,
                    seed: UInt32(bitPattern: Int32(truncatingIfNeeded: seed)),
                    speed: Float(speed),
                    onChunk: { chunk in
                        self.sendEvent("onKantiChunk", ["pcmBase64": chunk.base64EncodedString()])
                    },
                    error: &err
                )
                if total <= 0 {
                    promise.reject("SYNTHESIS_FAILED", err?.localizedDescription ?? "Synthesis failed")
                } else {
                    promise.resolve(total)
                }
            }
        }

        AsyncFunction("speak") { (text: String, seed: Int, speed: Double, promise: Promise) in
            self.queue.async {
                do {
                    let data = try KantiNativeBridge.sayPcmData(text, seed: UInt32(bitPattern: Int32(truncatingIfNeeded: seed)), speed: Float(speed))
                    try self.playPcmData(data)
                    promise.resolve(nil)
                } catch {
                    promise.reject("AUDIO_ERROR", error.localizedDescription)
                }
            }
        }

        AsyncFunction("stop") { (promise: Promise) in
            self.stopPlayback()
            promise.resolve(nil)
        }
    }

    private func playPcmData(_ data: Data) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)

        guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 24000, channels: 1, interleaved: false) else {
            throw NSError(domain: "KantiTts", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid audio format"])
        }
        let sampleCount = data.count / 2
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleCount)),
              let dst = buffer.floatChannelData?[0] else {
            throw NSError(domain: "KantiTts", code: -2, userInfo: [NSLocalizedDescriptionKey: "Buffer allocation failed"])
        }
        buffer.frameLength = AVAudioFrameCount(sampleCount)
        data.withUnsafeBytes { raw in
            let src = raw.bindMemory(to: Int16.self)
            for i in 0..<sampleCount {
                dst[i] = Float(src[i]) / 32768.0
            }
        }

        lock.lock()
        generation &+= 1
        let myGen = generation
        let eng = engine ?? AVAudioEngine()
        let node = playerNode ?? AVAudioPlayerNode()
        if engine == nil {
            eng.attach(node)
            eng.connect(node, to: eng.mainMixerNode, format: format)
            engine = eng
            playerNode = node
        }
        node.stop()
        node.reset()
        if !eng.isRunning {
            do {
                try eng.start()
            } catch {
                lock.unlock()
                try? session.setActive(false, options: [.notifyOthersOnDeactivation])
                throw error
            }
        }
        lock.unlock()

        let sem = DispatchSemaphore(value: 0)
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in
            sem.signal()
        }
        node.play()
        sem.wait()

        lock.lock()
        let isCurrent = (generation == myGen)
        lock.unlock()
        if isCurrent {
            try? session.setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }

    private func stopPlayback() {
        lock.lock()
        generation &+= 1
        let node = playerNode
        let eng = engine
        lock.unlock()
        node?.stop()
        node?.reset()
        eng?.pause()
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
#endif
