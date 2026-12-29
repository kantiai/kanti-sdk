import Flutter
import AVFoundation

@_silgen_name("kanti_sample_rate")
private func kantiAnchorFfiSymbols() -> Int32

public final class KantiTtsPlugin: NSObject, FlutterPlugin {
    private let queue = DispatchQueue(label: "com.kantiai.flutter.audio", qos: .userInitiated)
    private let lock = NSLock()
    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var generation: UInt64 = 0

    public static func register(with registrar: FlutterPluginRegistrar) {
        _ = kantiAnchorFfiSymbols()
        let channel = FlutterMethodChannel(name: "com.kantiai.kanti_tts/audio", binaryMessenger: registrar.messenger())
        let instance = KantiTtsPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "playPcm":
            guard let args = call.arguments as? [String: Any],
                  let typedData = args["pcm"] as? FlutterStandardTypedData,
                  let rate = args["sampleRate"] as? Int else {
                result(FlutterError(code: "AUDIO_ERROR", message: "Invalid PCM arguments", details: nil))
                return
            }
            let data = typedData.data
            queue.async {
                do {
                    try self.play(data: data, sampleRate: Double(rate))
                    DispatchQueue.main.async { result(nil) }
                } catch {
                    DispatchQueue.main.async {
                        result(FlutterError(code: "AUDIO_ERROR", message: error.localizedDescription, details: nil))
                    }
                }
            }
        case "stop":
            stopPlayback()
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func play(data: Data, sampleRate: Double) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)

        guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false) else {
            throw NSError(domain: "KantiTts", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid format"])
        }
        let samples = data.count / 2
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples)),
              let dst = buffer.floatChannelData?[0] else {
            throw NSError(domain: "KantiTts", code: -2, userInfo: [NSLocalizedDescriptionKey: "Buffer allocation failed"])
        }
        buffer.frameLength = AVAudioFrameCount(samples)
        data.withUnsafeBytes { raw in
            let src = raw.bindMemory(to: Int16.self)
            for i in 0..<samples {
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
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in sem.signal() }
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
