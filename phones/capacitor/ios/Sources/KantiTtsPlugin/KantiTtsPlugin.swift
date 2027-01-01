import Foundation
import AVFoundation
import Capacitor
#if canImport(CKantiCap)
import CKantiCap
#endif

@objc(KantiTtsPlugin)
public final class KantiTtsPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "KantiTtsPlugin"
    public let jsName = "KantiTts"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "warmUp", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sayBase64", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "streamBase64", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "speak", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stop", returnType: CAPPluginReturnPromise)
    ]

    private let worker = DispatchQueue(label: "com.kantiai.capacitor.worker", qos: .userInitiated)
    private let audioLock = NSLock()
    private var inited = false
    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var generation: UInt64 = 0

    @objc func warmUp(_ call: CAPPluginCall) {
        worker.async {
            self.ensureInit()
            call.resolve()
        }
    }

    @objc func sayBase64(_ call: CAPPluginCall) {
        guard let text = call.getString("text"), !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            call.reject("Text must not be empty or whitespace.", "EMPTY_TEXT")
            return
        }
        let seed = UInt32(truncatingIfNeeded: call.getInt("seed") ?? 0x5EED1234)
        let speed = Float(call.getDouble("speed") ?? 1)
        worker.async {
            guard let data = self.synthesizeData(text: text, seed: seed, speed: speed) else {
                call.reject("Kanti Tiny produced no speech.", "SYNTHESIS_FAILED")
                return
            }
            call.resolve(["pcmBase64": data.base64EncodedString()])
        }
    }

    @objc func streamBase64(_ call: CAPPluginCall) {
        guard let text = call.getString("text"), !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            call.reject("Text must not be empty or whitespace.", "EMPTY_TEXT")
            return
        }
        let seed = UInt32(truncatingIfNeeded: call.getInt("seed") ?? 0x5EED1234)
        let speed = Float(call.getDouble("speed") ?? 1)
        worker.async {
            self.ensureInit()
            final class Box {
                let emit: (Data) -> Void
                init(_ emit: @escaping (Data) -> Void) { self.emit = emit }
            }
            let box = Box { chunk in
                self.notifyListeners("kantiChunk", data: ["pcmBase64": chunk.base64EncodedString()])
            }
            let total: Int32 = text.withCString { cstr in
                kt_speed(speed)
                let ptr = Unmanaged.passUnretained(box).toOpaque()
                return ckanti_say(cstr, seed == 0 ? 0x5EED1234 : seed, { pcm, n, user in
                    guard let pcm, n > 0, let user else { return }
                    let holder = Unmanaged<Box>.fromOpaque(user).takeUnretainedValue()
                    holder.emit(Data(bytes: pcm, count: Int(n) * MemoryLayout<Int16>.size))
                }, ptr)
            }
            if total <= 0 {
                call.reject("Kanti Tiny produced no speech.", "SYNTHESIS_FAILED")
            } else {
                call.resolve(["samples": Int(total)])
            }
        }
    }

    @objc func speak(_ call: CAPPluginCall) {
        guard let text = call.getString("text"), !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            call.reject("Text must not be empty or whitespace.", "EMPTY_TEXT")
            return
        }
        let seed = UInt32(truncatingIfNeeded: call.getInt("seed") ?? 0x5EED1234)
        let speed = Float(call.getDouble("speed") ?? 1)
        worker.async {
            guard let data = self.synthesizeData(text: text, seed: seed, speed: speed) else {
                call.reject("Kanti Tiny produced no speech.", "SYNTHESIS_FAILED")
                return
            }
            do {
                try self.play(data: data)
                call.resolve()
            } catch {
                call.reject(error.localizedDescription, "AUDIO_ERROR", error)
            }
        }
    }

    @objc func stop(_ call: CAPPluginCall) {
        audioLock.lock()
        generation &+= 1
        let node = playerNode
        let eng = engine
        audioLock.unlock()
        node?.stop()
        node?.reset()
        eng?.pause()
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        call.resolve()
    }

    private func ensureInit() {
        if !inited {
            kt_init()
            inited = true
        }
    }

    private func synthesizeData(text: String, seed: UInt32, speed: Float) -> Data? {
        ensureInit()
        final class Collector { var data = Data() }
        let collector = Collector()
        let total: Int32 = text.withCString { cstr in
            kt_speed(speed)
            let ptr = Unmanaged.passUnretained(collector).toOpaque()
            return ckanti_say(cstr, seed == 0 ? 0x5EED1234 : seed, { pcm, n, user in
                guard let pcm, n > 0, let user else { return }
                let holder = Unmanaged<Collector>.fromOpaque(user).takeUnretainedValue()
                holder.data.append(UnsafeBufferPointer(start: pcm, count: Int(n)))
            }, ptr)
        }
        return total > 0 && !collector.data.isEmpty ? collector.data : nil
    }

    private func play(data: Data) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)

        guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 24000, channels: 1, interleaved: false) else {
            throw NSError(domain: "KantiTts", code: -1)
        }
        let count = data.count / 2
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
              let dst = buffer.floatChannelData?[0] else {
            throw NSError(domain: "KantiTts", code: -2)
        }
        buffer.frameLength = AVAudioFrameCount(count)
        data.withUnsafeBytes { raw in
            let src = raw.bindMemory(to: Int16.self)
            for i in 0..<count {
                dst[i] = Float(src[i]) / 32768.0
            }
        }

        audioLock.lock()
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
                audioLock.unlock()
                try? session.setActive(false, options: [.notifyOthersOnDeactivation])
                throw error
            }
        }
        audioLock.unlock()

        let sem = DispatchSemaphore(value: 0)
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in sem.signal() }
        node.play()
        sem.wait()

        audioLock.lock()
        let isCurrent = (generation == myGen)
        audioLock.unlock()
        if isCurrent {
            try? session.setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }
}
