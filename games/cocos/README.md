# Your Cocos Creator characters can talk

One script in your web game, and any node says any line you type. The voice is made in the player's browser, offline: 254 KB of voice and engine, no recordings, no API key.

![A game character with the line: The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=cocos&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

For Cocos Creator 3 with a web target.

1. Copy [KantiTiny.js](https://raw.githubusercontent.com/kantiai/kanti-tts-cocos/main/KantiTiny.js) into `assets`. In the Inspector tick **Import As Plugin**.
2. Add this component to a node that has a UITransform and a child called Mouth:

```ts
import { _decorator, Component, Node } from 'cc'

@_decorator.ccclass('Guide')
export class Guide extends Component {
  private voice: any

  start() {
    this.voice = (globalThis as any).Kanti.forNode(this.node)
    const mouth = this.node.getChildByName('Mouth')!
    this.node.on('loudness', (level: number) => mouth.setScale(1, 0.1 + level, 1))
    this.node.on(Node.EventType.TOUCH_END, () => this.voice.speak('The ferry leaves at six.'))
  }

  onDestroy() { this.voice.stop() }
}
```

## What you can call

| Call | What it does |
|---|---|
| `voice.speak(text)` | Plays the line. The promise resolves when it has been heard |
| `voice.stop()` | Stops at once |
| `voice.volume = 0.5` | From 0 to 1, also while the voice speaks |
| `voice.say(text)` | Gives you 24 kHz mono samples and plays nothing |
| Event `loudness` on the node | How loud the voice is, from 0 to 1, in every frame |

Browsers allow sound only after a click, a touch or a key, so start the first line from one of those. One voice, English only. Native builds are not supported: bake your lines to WAV files with the free [Voice Line Baker](https://github.com/kantiai/kanti-tts-baker).

## Test

The component above ran in the Cocos engine 3.8.8 in Chromium: a click, a line to its end, a moving mouth (`test/engine.py`). `test/run.sh` speaks 50 sentences with this script and compares every sample.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=cocos&utm_medium=listing)

Free for commercial games. Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game.
