# pipecat-kanti

**Your Pipecat bot can speak in two minutes, with no API key and no bill.** Kanti Tiny is an English voice of 254 KB, engine included. It runs inside your bot, and the first sound is there after about 4 milliseconds.

[![A phone call with a Pipecat bot that speaks with Kanti. Click to watch, 36 seconds](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/pipecat/assets/card.png)](https://github.com/kantiai/pipecat-kanti/blob/main/assets/demo.mp4)

[Watch the demo, with sound](https://github.com/kantiai/pipecat-kanti/blob/main/assets/demo.mp4) · [Type your own sentence and hear it](https://kantiai.com/?utm_source=pipecat&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Hear it now

```sh
pip install pipecat-kanti
curl -O https://raw.githubusercontent.com/kantiai/pipecat-kanti/main/example/hello.py
python hello.py
```

That runs a real pipeline and writes `hello.wav`.

## Use it in your bot

Put `KantiTTSService` where your text to speech service goes:

```python
from pipecat_kanti import KantiTTSService

tts = KantiTTSService()

pipeline = Pipeline(
    [
        transport.input(),
        stt,
        user_aggregator,
        llm,
        tts,
        transport.output(),
        assistant_aggregator,
    ]
)
```

## A whole voice bot without a key

[`example/bot.py`](https://github.com/kantiai/pipecat-kanti/blob/main/example/bot.py) listens with Moonshine, thinks with a model in [Ollama](https://ollama.com) and speaks with Kanti. All three run on your computer.

```sh
pip install pipecat-kanti "pipecat-ai[webrtc,runner,moonshine,silero,ollama]"
curl -O https://raw.githubusercontent.com/kantiai/pipecat-kanti/main/example/bot.py
ollama pull llama3.2
python bot.py
```

Open http://localhost:7860, press **Connect** and talk. When you talk over the bot, it stops.

## What you get

| | |
|---|---|
| First sound | about 4 ms after the text arrives (median of 50 sentences, Apple M4) |
| Speed | 8 seconds of speech in 0.2 seconds on the same machine |
| Audio | 24 kHz mono, 16 bit. Pipecat converts it for phone lines |
| Interruptions | the voice stops at once and is ready for the next sentence |
| Metrics | time to first byte and usage |
| Language | English |
| Runs on | macOS, Linux (Intel, AMD and Arm) and Windows |

One setting can change while the bot runs: `seed`. The same text and seed always give the same audio.

```python
tts = KantiTTSService(settings=KantiTTSService.Settings(seed=7))
```

An emoji on its own has nothing to say, so the voice leaves a tenth of a second of silence there.

## Compatibility

Tested with Pipecat v1.19.0 on Python 3.13. It needs Python 3.11 or later.

## Who makes this

Kanti AI makes the voice and maintains this package. Report a problem in the [issues](https://github.com/kantiai/kanti-sdk/issues).

Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=pipecat&utm_medium=listing).

## Licence

Apache-2.0, for this package and for the voice.
