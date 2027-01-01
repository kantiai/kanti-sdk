import Foundation
import XCTest
@testable import KantiTTS

final class KantiTTSTests: XCTestCase {
    private struct ExpectedRow {
        let index: Int
        let samples: Int
        let checksum: UInt32
    }

    private func fnv1a(_ pcm: [Int16]) -> UInt32 {
        var sum: UInt32 = 2166136261
        for sample in pcm {
            let v = UInt16(bitPattern: sample)
            sum = (sum ^ UInt32(v & 0xFF)) &* 16777619
            sum = (sum ^ UInt32(v >> 8)) &* 16777619
        }
        return sum
    }

    private func locateRepoTestDir() throws -> URL {
        // KantiTTSTests.swift lives at <repo>/swift/Tests/KantiTTSTests/KantiTTSTests.swift
        let thisFile = URL(fileURLWithPath: #filePath)
        let repoRoot = thisFile
            .deletingLastPathComponent() // KantiTTSTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // swift
            .deletingLastPathComponent() // repo root
        let candidate = repoRoot.appendingPathComponent("test")
        if FileManager.default.fileExists(atPath: candidate.appendingPathComponent("sentences.txt").path) {
            return candidate
        }
        let localCandidate = thisFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("test")
        if FileManager.default.fileExists(atPath: localCandidate.appendingPathComponent("sentences.txt").path) {
            return localCandidate
        }
        throw NSError(domain: "KantiTTSTests", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Could not locate test/sentences.txt from \(#filePath)"
        ])
    }

    private func loadTestCorpus() throws -> ([String], [ExpectedRow]) {
        let dir = try locateRepoTestDir()
        let sentencesRaw = try String(contentsOf: dir.appendingPathComponent("sentences.txt"), encoding: .utf8)
        let expectedRaw = try String(contentsOf: dir.appendingPathComponent("expected.txt"), encoding: .utf8)

        let sentences = sentencesRaw
            .split(whereSeparator: \.isNewline)
            .map(String.init)
        let expected = expectedRaw
            .split(whereSeparator: \.isNewline)
            .map { line -> ExpectedRow in
                let parts = line.split(separator: " ")
                precondition(parts.count == 3, "Invalid expected.txt row: \(line)")
                return ExpectedRow(
                    index: Int(parts[0])!,
                    samples: Int(parts[1])!,
                    checksum: UInt32(parts[2])!
                )
            }
        XCTAssertEqual(sentences.count, 50)
        XCTAssertEqual(expected.count, 50)
        return (sentences, expected)
    }

    func testConstants() {
        XCTAssertEqual(Kanti.sampleRate, 24000)
        XCTAssertEqual(Kanti.defaultSeed, 0x5EED1234)
    }

    func testAll50SentencesSayExactMatch() throws {
        let (sentences, expected) = try loadTestCorpus()
        for (sentence, exp) in zip(sentences, expected) {
            let pcm = try Kanti.say(sentence)
            XCTAssertEqual(
                pcm.count,
                exp.samples,
                "Sentence \(exp.index) sample count mismatch"
            )
            XCTAssertEqual(
                fnv1a(pcm),
                exp.checksum,
                "Sentence \(exp.index) checksum mismatch"
            )
        }
    }

    func testAll50SentencesAsyncStreamExactMatch() async throws {
        let (sentences, expected) = try loadTestCorpus()
        for (sentence, exp) in zip(sentences, expected) {
            var collected: [Int16] = []
            collected.reserveCapacity(exp.samples)
            var chunkCount = 0
            for try await chunk in Kanti.stream(sentence) {
                XCTAssertGreaterThan(chunk.count, 0)
                XCTAssertLessThanOrEqual(chunk.count, 192)
                collected.append(contentsOf: chunk)
                chunkCount += 1
            }
            XCTAssertGreaterThan(chunkCount, 0)
            XCTAssertEqual(collected.count, exp.samples, "Stream sentence \(exp.index) count mismatch")
            XCTAssertEqual(fnv1a(collected), exp.checksum, "Stream sentence \(exp.index) checksum mismatch")
        }
    }

    func testSpeakingSpeedMatchesEngine() async throws {
        let (sentences, expected) = try loadTestCorpus()
        let file = try locateRepoTestDir().appendingPathComponent("../../test/speed.txt").standardizedFileURL
        let rows = try String(contentsOf: file, encoding: .utf8).split(whereSeparator: \.isNewline).map { $0.split(separator: " ") }
        XCTAssertEqual(rows.count, 50)
        for row in rows {
            let text = sentences[Int(row[0])! - 1]
            let pcm = try await Kanti.say(text, speed: Float(row[1])!)
            XCTAssertEqual(pcm.count, Int(row[2])!, "Line \(row[0]) at \(row[1])")
            XCTAssertEqual(fnv1a(pcm), UInt32(row[3])!, "Line \(row[0]) at \(row[1])")
            var streamed: [Int16] = []
            for try await chunk in Kanti.stream(text, speed: Float(row[1])!) { streamed += chunk }
            XCTAssertEqual(streamed, pcm)
        }
        let fast = try await Kanti.say(sentences[0], speed: 2), held = try await Kanti.say(sentences[0], speed: 9)
        XCTAssertEqual(held, fast)
        let slow = try await Kanti.say(sentences[0], speed: 0.5), still = try await Kanti.say(sentences[0], speed: 0)
        XCTAssertEqual(still, slow)
        let normal = try await Kanti.say(sentences[0], speed: 1), plain = try await Kanti.say(sentences[0])
        XCTAssertEqual(fnv1a(normal), expected[0].checksum)
        XCTAssertEqual(plain, normal)
    }

    func testSayWavMatchesPcm() async throws {
        let sentence = "Good morning, the coffee is ready."
        let pcm = try await Kanti.say(sentence)
        let wav = try await Kanti.sayWav(sentence)

        XCTAssertEqual(wav.count, 44 + pcm.count * 2)
        XCTAssertEqual(String(decoding: wav[0..<4], as: UTF8.self), "RIFF")
        XCTAssertEqual(String(decoding: wav[8..<12], as: UTF8.self), "WAVE")

        // Verify sample rate at byte offset 24..28
        let rate = wav.withUnsafeBytes { raw in
            raw.loadUnaligned(fromByteOffset: 24, as: UInt32.self).littleEndian
        }
        XCTAssertEqual(Int(rate), Kanti.sampleRate)

        // Verify payload bytes match PCM
        var decoded: [Int16] = []
        decoded.reserveCapacity(pcm.count)
        wav.withUnsafeBytes { raw in
            for i in 0..<pcm.count {
                let lo = UInt16(raw[44 + i * 2])
                let hi = UInt16(raw[44 + i * 2 + 1])
                decoded.append(Int16(bitPattern: lo | (hi << 8)))
            }
        }
        XCTAssertEqual(decoded, pcm)
    }

    func testEmptyAndWhitespaceRejectedSync() {
        for bad in ["", " ", "   \t\n  "] {
            XCTAssertThrowsError(try Kanti.say(bad)) { err in
                XCTAssertEqual(err as? KantiError, .emptyText)
            }
            XCTAssertThrowsError(try Kanti.sayWav(bad)) { err in
                XCTAssertEqual(err as? KantiError, .emptyText)
            }
            XCTAssertThrowsError(try Kanti.stream(bad) { _ in }) { err in
                XCTAssertEqual(err as? KantiError, .emptyText)
            }
        }
    }

    func testEmptyAndWhitespaceRejectedAsync() async {
        for bad in ["", " ", "   \t\n  "] {
            do {
                _ = try await Kanti.say(bad)
                XCTFail("Expected emptyText error for async say")
            } catch {
                XCTAssertEqual(error as? KantiError, .emptyText)
            }
            do {
                _ = try await Kanti.sayWav(bad)
                XCTFail("Expected emptyText error for async sayWav")
            } catch {
                XCTAssertEqual(error as? KantiError, .emptyText)
            }
            do {
                for try await _ in Kanti.stream(bad) {}
                XCTFail("Expected emptyText error for async stream")
            } catch {
                XCTAssertEqual(error as? KantiError, .emptyText)
            }
            do {
                try await Kanti.speak(bad)
                XCTFail("Expected emptyText error for speak")
            } catch {
                XCTAssertEqual(error as? KantiError, .emptyText)
            }
        }
    }

    func testLongTextAllowed() async throws {
        let longText = Array(repeating: "Hello, welcome to Kanti Tiny on phones.", count: 12).joined(separator: " ")
        let pcm = try await Kanti.say(longText)
        XCTAssertGreaterThan(pcm.count, Kanti.sampleRate * 10)
        // Over the 1,023 phonemes of one engine call: spoken to its end, as in npm and Python
        let longer = try await Kanti.say(Array(repeating: "The boat left the harbour at noon and the wind was calm.", count: 40).joined(separator: " "))
        XCTAssertEqual(longer.count, 2636160)
        XCTAssertEqual(fnv1a(longer), 466356988)
    }

    func testConcurrentCallsSerialized() async throws {
        let (sentences, expected) = try loadTestCorpus()
        let subset = Array(zip(sentences.prefix(8), expected.prefix(8)))

        try await withThrowingTaskGroup(of: (Int, Int, UInt32).self) { group in
            for (sentence, exp) in subset {
                group.addTask {
                    let pcm = try await Kanti.say(sentence)
                    var sum: UInt32 = 2166136261
                    for sample in pcm {
                        let v = UInt16(bitPattern: sample)
                        sum = (sum ^ UInt32(v & 0xFF)) &* 16777619
                        sum = (sum ^ UInt32(v >> 8)) &* 16777619
                    }
                    return (exp.index, pcm.count, sum)
                }
            }
            var checked = 0
            for try await (idx, count, sum) in group {
                let exp = expected[idx - 1]
                XCTAssertEqual(count, exp.samples)
                XCTAssertEqual(sum, exp.checksum)
                checked += 1
            }
            XCTAssertEqual(checked, 8)
        }
    }

    func testAudioBufferConversion() throws {
        let pcm = try Kanti.say("Hello.")
        let buffer = try KantiAudioPlayer.makePCMBuffer(from: Array(pcm.prefix(192)))
        XCTAssertEqual(buffer.frameLength, 192)
        XCTAssertEqual(Int(buffer.format.sampleRate), Kanti.sampleRate)
        XCTAssertEqual(buffer.format.channelCount, 1)
    }

    func testMultipleInstancesSerializedGlobally() async throws {
        let (sentences, expected) = try loadTestCorpus()
        let a = Kanti()
        let b = Kanti()
        let c = Kanti()
        let instances = [a, b, c]

        try await withThrowingTaskGroup(of: (Int, Int, UInt32).self) { group in
            for i in 0..<6 {
                let inst = instances[i % instances.count]
                let sentence = sentences[i]
                let exp = expected[i]
                group.addTask {
                    let pcm = try await inst.say(sentence)
                    var sum: UInt32 = 2166136261
                    for sample in pcm {
                        let v = UInt16(bitPattern: sample)
                        sum = (sum ^ UInt32(v & 0xFF)) &* 16777619
                        sum = (sum ^ UInt32(v >> 8)) &* 16777619
                    }
                    return (exp.index, pcm.count, sum)
                }
            }
            var verified = 0
            for try await (idx, count, sum) in group {
                let exp = expected[idx - 1]
                XCTAssertEqual(count, exp.samples)
                XCTAssertEqual(sum, exp.checksum)
                verified += 1
            }
            XCTAssertEqual(verified, 6)
        }
    }

    func testAVAudioEngineOfflineRendering() async throws {
        let sentence = "Good morning, the coffee is ready."
        let pcm = try await Kanti.say(sentence)
        let rendered = try await Kanti.renderOffline(sentence)

        XCTAssertEqual(rendered.count, pcm.count)
        var energy: Double = 0
        var maxDiff: Float = 0
        for i in 0..<pcm.count {
            let expected = Float(pcm[i]) / 32768.0
            energy += Double(rendered[i] * rendered[i])
            let diff = abs(rendered[i] - expected)
            if diff > maxDiff { maxDiff = diff }
        }
        let rms = sqrt(energy / Double(rendered.count))
        XCTAssertGreaterThan(rms, 0.01, "Rendered offline audio must contain audible speech energy")
        XCTAssertLessThan(maxDiff, 1e-4, "Offline AVAudioEngine output should match input Float32 PCM")
    }
}
