import 'dart:typed_data';
import 'package:flutter/services.dart';

import 'kanti_tts.dart';
export 'kanti_tts.dart';

/// Flutter platform channel bridge for [KantiTts.speak] and [KantiTts.stop].
/// Call [KantiTtsFlutter.registerAudio] once (or call [KantiTtsFlutter.speak] directly).
class KantiTtsFlutter {
  static const MethodChannel _channel = MethodChannel('com.kantiai.kanti_tts/audio');
  static bool _registered = false;

  static void registerAudio() {
    if (_registered) return;
    _registered = true;
    KantiTts.audioSink = (Int16List pcm, int sampleRate) async {
      final bytes = pcm.buffer.asUint8List(pcm.offsetInBytes, pcm.lengthInBytes);
      await _channel.invokeMethod<void>('playPcm', <String, Object>{
        'pcm': bytes,
        'sampleRate': sampleRate,
      });
    };
    KantiTts.stopAudioHandler = () async {
      await _channel.invokeMethod<void>('stop');
    };
  }

  static Future<void> speak(String text, {int? seed}) {
    registerAudio();
    return KantiTts.speak(text, seed: seed);
  }

  static Future<void> stop() {
    registerAudio();
    return KantiTts.stop();
  }

  /// Returns native audio playback statistics for the most recent playback session.
  static Future<Map<String, Object?>> getLastPlaybackStats() async {
    final result = await _channel.invokeMapMethod<String, Object?>('getLastPlaybackStats');
    return result ?? const <String, Object?>{};
  }
}
