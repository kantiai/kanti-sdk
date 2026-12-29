import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'kanti_error.dart';

typedef _SampleRateNative = Int32 Function();
typedef _SampleRateDart = int Function();

typedef _DefaultSeedNative = Uint32 Function();
typedef _DefaultSeedDart = int Function();

typedef _InitNative = Int32 Function();
typedef _InitDart = int Function();

typedef _SayPcmNative = Int32 Function(
  Pointer<Uint8> text,
  Uint32 seed,
  Pointer<Pointer<Int16>> outPcm,
  Pointer<Int32> outSamples,
);
typedef _SayPcmDart = int Function(
  Pointer<Uint8> text,
  int seed,
  Pointer<Pointer<Int16>> outPcm,
  Pointer<Int32> outSamples,
);

typedef _SayWavNative = Int32 Function(
  Pointer<Uint8> text,
  Uint32 seed,
  Pointer<Pointer<Uint8>> outWav,
  Pointer<Int32> outBytes,
);
typedef _SayWavDart = int Function(
  Pointer<Uint8> text,
  int seed,
  Pointer<Pointer<Uint8>> outWav,
  Pointer<Int32> outBytes,
);

typedef ChunkCallbackNative = Void Function(Pointer<Int16> pcm, Int32 count);

typedef _StreamNative = Int32 Function(
  Pointer<Uint8> text,
  Uint32 seed,
  Pointer<NativeFunction<ChunkCallbackNative>> cb,
);
typedef _StreamDart = int Function(
  Pointer<Uint8> text,
  int seed,
  Pointer<NativeFunction<ChunkCallbackNative>> cb,
);

typedef _AllocNative = Pointer<Void> Function(Size bytes);
typedef _AllocDart = Pointer<Void> Function(int bytes);

typedef _FreeNative = Void Function(Pointer<Void> ptr);
typedef _FreeDart = void Function(Pointer<Void> ptr);

class KantiBindings {
  static const int ok = 0;
  static const int errNull = -1;
  static const int errEmpty = -2;
  static const int errSynth = -3;
  static const int errOom = -4;

  final DynamicLibrary _lib;
  late final _SampleRateDart sampleRate;
  late final _DefaultSeedDart defaultSeed;
  late final _InitDart init;
  late final _SayPcmDart sayPcm;
  late final _SayWavDart sayWav;
  late final _StreamDart streamNative;
  late final _AllocDart alloc;
  late final _FreeDart free;

  KantiBindings(this._lib) {
    sampleRate = _lib.lookupFunction<_SampleRateNative, _SampleRateDart>('kanti_sample_rate');
    defaultSeed = _lib.lookupFunction<_DefaultSeedNative, _DefaultSeedDart>('kanti_default_seed');
    init = _lib.lookupFunction<_InitNative, _InitDart>('kanti_init');
    sayPcm = _lib.lookupFunction<_SayPcmNative, _SayPcmDart>('kanti_say_pcm');
    sayWav = _lib.lookupFunction<_SayWavNative, _SayWavDart>('kanti_say_wav');
    streamNative = _lib.lookupFunction<_StreamNative, _StreamDart>('kanti_stream');
    alloc = _lib.lookupFunction<_AllocNative, _AllocDart>('kanti_alloc');
    free = _lib.lookupFunction<_FreeNative, _FreeDart>('kanti_free');
  }

  static DynamicLibrary openLibrary({String? overridePath}) {
    if (overridePath != null && overridePath.isNotEmpty) {
      return DynamicLibrary.open(overridePath);
    }
    if (Platform.isIOS || Platform.isMacOS) {
      try {
        return DynamicLibrary.open('kanti_tts.framework/kanti_tts');
      } catch (_) {
        return DynamicLibrary.process();
      }
    }
    if (Platform.isAndroid) {
      return DynamicLibrary.open('libkanti_tts_ffi.so');
    }
    throw UnsupportedError('Unsupported platform: ${Platform.operatingSystem}');
  }

  Pointer<Uint8> allocCString(String text) {
    final encoded = utf8.encode(text);
    final ptr = alloc(encoded.length + 1).cast<Uint8>();
    if (ptr == nullptr) {
      throw const KantiException(KantiErrorCode.outOfMemory, 'Out of memory.');
    }
    final view = ptr.asTypedList(encoded.length + 1);
    view.setRange(0, encoded.length, encoded);
    view[encoded.length] = 0;
    return ptr;
  }

  KantiException exceptionForCode(int code) {
    switch (code) {
      case errEmpty:
      case errNull:
        return const KantiException(
          KantiErrorCode.emptyText,
          'Text must not be empty or whitespace.',
        );
      case errOom:
        return const KantiException(KantiErrorCode.outOfMemory, 'Out of memory.');
      default:
        return const KantiException(
          KantiErrorCode.synthesisFailed,
          'Kanti Tiny produced no speech for the input text.',
        );
    }
  }

  Int16List saySync(String text, int seed) {
    final cText = allocCString(text);
    final outPcmPtr = alloc(sizeOf<Pointer<Int16>>()).cast<Pointer<Int16>>();
    final outSamplesPtr = alloc(sizeOf<Int32>()).cast<Int32>();
    try {
      final rc = sayPcm(cText, seed, outPcmPtr, outSamplesPtr);
      if (rc != ok) {
        throw exceptionForCode(rc);
      }
      final pcmPtr = outPcmPtr.value;
      final count = outSamplesPtr.value;
      if (pcmPtr == nullptr || count <= 0) {
        throw const KantiException(
          KantiErrorCode.synthesisFailed,
          'Kanti Tiny produced no speech for the input text.',
        );
      }
      try {
        return Int16List.fromList(pcmPtr.asTypedList(count));
      } finally {
        free(pcmPtr.cast<Void>());
      }
    } finally {
      free(cText.cast<Void>());
      free(outPcmPtr.cast<Void>());
      free(outSamplesPtr.cast<Void>());
    }
  }

  Uint8List sayWavSync(String text, int seed) {
    final cText = allocCString(text);
    final outWavPtr = alloc(sizeOf<Pointer<Uint8>>()).cast<Pointer<Uint8>>();
    final outBytesPtr = alloc(sizeOf<Int32>()).cast<Int32>();
    try {
      final rc = sayWav(cText, seed, outWavPtr, outBytesPtr);
      if (rc != ok) {
        throw exceptionForCode(rc);
      }
      final wavPtr = outWavPtr.value;
      final count = outBytesPtr.value;
      if (wavPtr == nullptr || count <= 0) {
        throw const KantiException(
          KantiErrorCode.synthesisFailed,
          'Kanti Tiny produced no speech for the input text.',
        );
      }
      try {
        return Uint8List.fromList(wavPtr.asTypedList(count));
      } finally {
        free(wavPtr.cast<Void>());
      }
    } finally {
      free(cText.cast<Void>());
      free(outWavPtr.cast<Void>());
      free(outBytesPtr.cast<Void>());
    }
  }

  int streamSync(String text, int seed, void Function(Int16List) onChunk) {
    final cText = allocCString(text);
    final callable = NativeCallable<ChunkCallbackNative>.isolateLocal(
      (Pointer<Int16> pcm, int count) {
        if (pcm != nullptr && count > 0) {
          onChunk(Int16List.fromList(pcm.asTypedList(count)));
        }
      },
    );
    try {
      final rc = streamNative(cText, seed, callable.nativeFunction);
      if (rc < 0) {
        throw exceptionForCode(rc);
      }
      return rc;
    } finally {
      callable.close();
      free(cText.cast<Void>());
    }
  }
}
