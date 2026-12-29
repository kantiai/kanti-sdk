import Foundation
import KantiTTS

// Example: synthesize a WAV file and play speech through AVAudioEngine.
@main
struct SpeakExample {
    static func main() async throws {
        let wav = try await Kanti.sayWav("Your coffee is ready.")
        try wav.write(to: URL(fileURLWithPath: "kanti.wav"))
        print("Wrote kanti.wav (\(wav.count) bytes, \(Kanti.sampleRate) Hz)")

        try await Kanti.speak("Your coffee is ready.")
    }
}
