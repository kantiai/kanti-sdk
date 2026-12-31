# livekit-plugins-kanti

**Give your LiveKit agent a voice that costs nothing per minute.** Kanti Tiny is an English voice of 254 KB, engine included. It runs inside your agent, needs no API key, and LiveKit measures about 4 milliseconds to the first sound.

[![A LiveKit agent that speaks with Kanti](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/livekit/assets/card.png)](https://kantiai.com/?utm_source=livekit&utm_medium=listing)

[Type your own sentence and hear it](https://kantiai.com/?utm_source=livekit&utm_medium=listing) · [Source](https://github.com/kantiai/kanti-sdk/tree/main/integrations/livekit) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Hear it now

No key, no server and no room needed. A real `AgentSession` says one line into `hello.wav`:

```sh
pip install livekit-plugins-kanti
curl -O https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/livekit/example/hello.py
python hello.py
```

## Use it in your agent

```python
from livekit.agents import AgentSession
from livekit.plugins import kanti

session = AgentSession(
    stt=...,
    llm=...,
    tts=kanti.TTS(),
)
```

[`example/agent.py`](https://github.com/kantiai/kanti-sdk/blob/main/integrations/livekit/example/agent.py) is a whole agent. Only its ears and its brain need a key.

It is also a good last entry in a [`FallbackAdapter`](https://docs.livekit.io/agents/build/events/#fallbackadapter). When your cloud voice is down, the agent keeps talking:

```python
from livekit.agents import tts

voice = tts.FallbackAdapter([your_cloud_voice, kanti.TTS()])
```

## What you get

| | |
|---|---|
| First sound | about 4 ms (`ttfb` from LiveKit's own metrics, median of 48 sentences, Apple M4) |
| Audio | 24 kHz mono, 16 bit |
| Long answers | spoken sentence by sentence while the model writes |
| Language | English |
| Runs on | macOS, Linux (Intel, AMD and Arm) and Windows |

`kanti.TTS(seed=7)` changes the delivery a little. The same text and seed always give the same audio.

An emoji on its own has nothing to say, so the voice leaves a tenth of a second of silence there.

Tested with livekit-agents 1.9.7 on Python 3.13. It needs Python 3.10 or later.

## Who makes this

Kanti AI makes the voice and maintains this plugin. Report a problem in the [issues](https://github.com/kantiai/kanti-sdk/issues). Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=livekit&utm_medium=listing).

## Licence

Apache-2.0, for this plugin and for the voice.
