import React, {useEffect, useState} from 'react';
import {Text, View} from 'react-native';
import {say, sayWav, stream, speak} from '@kantiai/react-native-kanti-tts';
import {sentences, expected} from './proof';

function sum(pcm: Int16Array): string {
  let h = 2166136261;
  for (let i = 0; i < pcm.length; i++) {
    const v = pcm[i] & 0xffff;
    h = Math.imul(h ^ (v & 255), 16777619) >>> 0;
    h = Math.imul(h ^ (v >> 8), 16777619) >>> 0;
  }
  return String(h);
}

// A release build only writes errors to the iPhone log, so the result goes there.
export default function App() {
  const [line, setLine] = useState('KANTI starting');
  useEffect(() => {
    (async () => {
      let ok = 0;
      for (let i = 0; i < sentences.length; i++) {
        const pcm = await say(sentences[i]);
        if (`${i + 1} ${pcm.length} ${sum(pcm)}` === expected[i]) { ok++; } else { console.error(`KANTI line ${i + 1} differs: ${pcm.length} ${sum(pcm)}`); }
      }
      const wav = await sayWav('Hello.');
      let chunks = 0;
      await stream('Hello.', () => { chunks++; });
      await speak('Your coffee is ready.');
      const done = `KANTI-PROOF ${ok} of ${sentences.length}, wav ${wav.length}, chunks ${chunks}, spoke`;
      console.error(done);
      setLine(done);
    })().catch(e => { console.error(`KANTI-PROOF FAILED ${e}`); setLine(String(e)); });
  }, []);
  return <View style={{padding: 60}}><Text>{line}</Text></View>;
}
