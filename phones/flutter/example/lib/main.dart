import 'package:flutter/material.dart';
import 'package:kanti_tts/kanti_tts_flutter.dart';

void main() => runApp(const MaterialApp(home: KantiDemoPage()));

class KantiDemoPage extends StatelessWidget {
  const KantiDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => KantiTtsFlutter.speak('Your coffee is ready.'),
          child: const Text('Speak'),
        ),
      ),
    );
  }
}
