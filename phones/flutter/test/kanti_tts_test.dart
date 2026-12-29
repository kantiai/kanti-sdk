import 'dart:io';
import 'dart:typed_data';

import '../lib/kanti_tts.dart';

int fnv1a(Int16List pcm) {
  var sum = 2166136261;
  for (var i = 0; i < pcm.length; i++) {
    final v = pcm[i] & 0xFFFF;
    sum = ((sum ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF;
    sum = ((sum ^ ((v >> 8) & 0xFF)) * 16777619) & 0xFFFFFFFF;
  }
  return sum;
}

void expectEq(Object? got, Object? want, String label) {
  if (got != want) {
    throw StateError('FAIL [$label]: got=$got want=$want');
  }
}

void expectTrue(bool cond, String label) {
  if (!cond) {
    throw StateError('FAIL [$label]');
  }
}

Future<void> main() async {
  final libPath = Platform.environment['KANTI_FLUTTER_LIB'];
  expectTrue(libPath != null && libPath.isNotEmpty, 'KANTI_FLUTTER_LIB set');
  KantiTts.libraryPath = libPath;

  expectEq(KantiTts.sampleRate, 24000, 'sampleRate');
  expectEq(KantiTts.defaultSeed, 0x5EED1234, 'defaultSeed');

  final repoRoot = Directory.fromUri(Platform.script.resolve('../..')).path;
  final sentences = File('$repoRoot/test/sentences.txt')
      .readAsLinesSync()
      .where((l) => l.isNotEmpty)
      .toList();
  final expected = File('$repoRoot/test/expected.txt')
      .readAsLinesSync()
      .where((l) => l.isNotEmpty)
      .map((line) {
    final parts = line.trim().split(RegExp(r'\s+'));
    return (int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }).toList();

  expectEq(sentences.length, 50, 'sentences count');
  expectEq(expected.length, 50, 'expected count');

  await KantiTts.warmUp();

  // 1. All 50 sentences via say()
  for (var i = 0; i < 50; i++) {
    final pcm = await KantiTts.say(sentences[i]);
    expectEq(pcm.length, expected[i].$2, 'say[${i + 1}] samples');
    expectEq(fnv1a(pcm), expected[i].$3, 'say[${i + 1}] fnv1a');
  }

  // 2. All 50 sentences via stream() across background Isolate
  for (var i = 0; i < 50; i++) {
    final chunks = <Int16List>[];
    await for (final chunk in KantiTts.stream(sentences[i])) {
      expectTrue(chunk.isNotEmpty && chunk.length <= 192, 'chunk size');
      chunks.add(chunk);
    }
    final total = chunks.fold<int>(0, (acc, c) => acc + c.length);
    expectEq(total, expected[i].$2, 'stream[${i + 1}] samples');
    final merged = Int16List(total);
    var offset = 0;
    for (final c in chunks) {
      merged.setRange(offset, offset + c.length, c);
      offset += c.length;
    }
    expectEq(fnv1a(merged), expected[i].$3, 'stream[${i + 1}] fnv1a');
  }

  // 3. sayWav() header and payload check
  const sampleLine = 'Good morning, the coffee is ready.';
  final pcmRef = await KantiTts.say(sampleLine);
  final wav = await KantiTts.sayWav(sampleLine);
  expectEq(wav.length, 44 + pcmRef.length * 2, 'wav size');
  expectEq(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF', 'RIFF');
  expectEq(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE', 'WAVE');
  final bd = ByteData.sublistView(wav);
  expectEq(bd.getUint32(24, Endian.little), 24000, 'wav sample rate');
  expectEq(bd.getUint16(22, Endian.little), 1, 'wav channels');
  expectEq(bd.getUint16(34, Endian.little), 16, 'wav bits');
  for (var i = 0; i < pcmRef.length; i++) {
    expectEq(bd.getInt16(44 + i * 2, Endian.little), pcmRef[i], 'wav sample $i');
  }

  // 4. Empty/whitespace text rejected with typed KantiException
  for (final bad in ['', ' ', '   \t\n ']) {
    var threw = false;
    try {
      await KantiTts.say(bad);
    } on KantiException catch (e) {
      threw = true;
      expectEq(e.code, KantiErrorCode.emptyText, 'empty say code');
    }
    expectTrue(threw, 'say rejected "$bad"');

    var streamThrew = false;
    try {
      await for (final _ in KantiTts.stream(bad)) {}
    } on KantiException catch (e) {
      streamThrew = true;
      expectEq(e.code, KantiErrorCode.emptyText, 'empty stream code');
    }
    expectTrue(streamThrew, 'stream rejected "$bad"');
  }

  // 5. Long text and concurrent isolate calls serialized
  final longText = List.filled(12, 'Hello, welcome to Kanti Tiny on Flutter.').join(' ');
  final longPcm = await KantiTts.say(longText);
  expectTrue(longPcm.length > KantiTts.sampleRate * 10, 'long text');

  final results = await Future.wait(
    List.generate(6, (i) => KantiTts.say(sentences[i])),
  );
  for (var i = 0; i < 6; i++) {
    expectEq(results[i].length, expected[i].$2, 'concurrent[$i] len');
    expectEq(fnv1a(results[i]), expected[i].$3, 'concurrent[$i] fnv1a');
  }

  // 6. Audio sink speak() & stop()
  var playedSamples = 0;
  var stopped = false;
  KantiTts.audioSink = (pcm, rate) async {
    expectEq(rate, 24000, 'sink rate');
    playedSamples = pcm.length;
  };
  KantiTts.stopAudioHandler = () async {
    stopped = true;
  };
  await KantiTts.speak('Your coffee is ready.');
  await KantiTts.stop();
  expectTrue(playedSamples > 0, 'speak called sink');
  expectTrue(stopped, 'stop called handler');

  print('Flutter dart:ffi plugin: 50 of 50 sentences match (say + Isolate stream + sayWav + errors + concurrency)');
}
