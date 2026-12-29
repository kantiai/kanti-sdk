import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'src/bindings.dart';
import 'src/kanti_error.dart';

export 'src/kanti_error.dart';

/// Optional platform audio playback callback for [KantiTts.speak].
typedef KantiAudioSink = Future<void> Function(Int16List pcm, int sampleRate);

/// Kanti Tiny English text to speech for Flutter and Dart (24 kHz mono 16-bit PCM).
///
/// All synthesis runs on a background Dart isolate and serializes behind an async
/// queue so the Flutter UI isolate is never blocked.
class KantiTts {
  static const int sampleRate = 24000;
  static const int defaultSeed = 0x5EED1234;

  /// Optional explicit shared library path (used for host testing or custom builds).
  static String? libraryPath;

  /// Optional custom audio sink for [speak]. On Flutter apps, [KantiTtsFlutter]
  /// wires platform audio playback automatically.
  static KantiAudioSink? audioSink;

  /// Optional stop hook paired with [audioSink].
  static Future<void> Function()? stopAudioHandler;

  static Future<void> _queue = Future<void>.value();
  static int _speakGeneration = 0;

  static Future<T> _serialize<T>(Future<T> Function() work) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await work());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  static void _validate(String text) {
    if (text.trim().isEmpty) {
      throw const KantiException(
        KantiErrorCode.emptyText,
        'Text must not be empty or whitespace.',
      );
    }
  }

  static int _effectiveSeed(int? seed) => (seed == null || seed == 0) ? defaultSeed : seed;

  /// Unpack voice tables ahead of time on a background isolate.
  static Future<void> warmUp() {
    final libPath = libraryPath;
    return _serialize(() => Isolate.run(() {
          final bindings = KantiBindings(KantiBindings.openLibrary(overridePath: libPath));
          bindings.init();
        }));
  }

  /// Synthesize 24 kHz mono 16-bit PCM samples off the UI isolate.
  static Future<Int16List> say(String text, {int? seed}) {
    _validate(text);
    final useSeed = _effectiveSeed(seed);
    final libPath = libraryPath;
    return _serialize(() => Isolate.run(() {
          final bindings = KantiBindings(KantiBindings.openLibrary(overridePath: libPath));
          return bindings.saySync(text, useSeed);
        }));
  }

  /// Synthesize a complete 24 kHz mono 16-bit WAV byte buffer off the UI isolate.
  static Future<Uint8List> sayWav(String text, {int? seed}) {
    _validate(text);
    final useSeed = _effectiveSeed(seed);
    final libPath = libraryPath;
    return _serialize(() => Isolate.run(() {
          final bindings = KantiBindings(KantiBindings.openLibrary(overridePath: libPath));
          return bindings.sayWavSync(text, useSeed);
        }));
  }

  /// Stream 192-sample (8 ms) PCM chunks from a background isolate as they are synthesized.
  static Stream<Int16List> stream(String text, {int? seed}) {
    final controller = StreamController<Int16List>();
    if (text.trim().isEmpty) {
      controller.addError(const KantiException(
        KantiErrorCode.emptyText,
        'Text must not be empty or whitespace.',
      ));
      controller.close();
      return controller.stream;
    }

    final useSeed = _effectiveSeed(seed);
    final libPath = libraryPath;

    _serialize(() async {
      final receivePort = ReceivePort();
      final done = Completer<void>();

      final sub = receivePort.listen((message) {
        if (message is Int16List) {
          if (!controller.isClosed) {
            controller.add(message);
          }
        } else if (message is List && message.length == 2 && message[0] == 'error') {
          if (!controller.isClosed) {
            controller.addError(KantiException(
              KantiErrorCode.synthesisFailed,
              message[1].toString(),
            ));
          }
          if (!done.isCompleted) done.complete();
        } else if (message == 'done') {
          if (!done.isCompleted) done.complete();
        }
      });

      try {
        await Isolate.spawn(_streamIsolateEntry, [
          receivePort.sendPort,
          text,
          useSeed,
          libPath,
        ]);
        await done.future;
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
        }
      } finally {
        await sub.cancel();
        receivePort.close();
        if (!controller.isClosed) {
          await controller.close();
        }
      }
    });

    return controller.stream;
  }

  /// Stream 192-sample chunks to [onSamples] and return total sample count.
  static Future<int> streamWithCallback(
    String text,
    void Function(Int16List chunk) onSamples, {
    int? seed,
  }) async {
    var total = 0;
    await for (final chunk in stream(text, seed: seed)) {
      total += chunk.length;
      onSamples(chunk);
    }
    return total;
  }

  /// Synthesize off the UI isolate and play audio through the configured platform sink.
  static Future<void> speak(String text, {int? seed}) async {
    final myGen = ++_speakGeneration;
    final pcm = await say(text, seed: seed);
    if (myGen != _speakGeneration) {
      return;
    }
    final sink = audioSink;
    if (sink == null) {
      throw const KantiException(
        KantiErrorCode.audioError,
        'No audio playback sink configured. Import kanti_tts_flutter.dart in Flutter apps or set KantiTts.audioSink.',
      );
    }
    await sink(pcm, sampleRate);
  }

  /// Stop active playback if supported by the audio sink.
  static Future<void> stop() async {
    _speakGeneration++;
    final handler = stopAudioHandler;
    if (handler != null) {
      await handler();
    }
  }
}

void _streamIsolateEntry(List<Object?> args) {
  final sendPort = args[0]! as SendPort;
  final text = args[1]! as String;
  final seed = args[2]! as int;
  final libPath = args[3] as String?;

  try {
    final bindings = KantiBindings(KantiBindings.openLibrary(overridePath: libPath));
    bindings.streamSync(text, seed, (chunk) {
      sendPort.send(chunk);
    });
    sendPort.send('done');
  } catch (e) {
    sendPort.send(['error', e.toString()]);
  }
}
