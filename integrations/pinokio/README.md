# Kanti Text to Speech for Pinokio

**One click, and your computer talks.** Type a sentence, press Speak, save it as WAV. The whole English voice is 254 KB and runs on the CPU, so there is no model to wait for and no graphics card needed.

[![Type a line, press Speak](https://raw.githubusercontent.com/kantiai/kanti-pinokio/main/assets/card.png)](https://kantiai.com/?utm_source=pinokio&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=pinokio&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

In [Pinokio](https://pinokio.co), open **Discover > Download from URL** and paste:

```
https://github.com/kantiai/kanti-pinokio
```

Press **Install**, then **Start**.

## Use the voice from other apps

While it runs, it answers the same request as the OpenAI speech endpoint. The page shows its address. No API key.

```sh
curl http://127.0.0.1:PORT/v1/audio/speech -d '{"input": "Your picture is ready."}' -o ready.wav
```

```python
import requests

wav = requests.post("http://127.0.0.1:PORT/v1/audio/speech", json={"input": "Your picture is ready."}).content
open("ready.wav", "wb").write(wav)
```

```js
const answer = await fetch('http://127.0.0.1:PORT/v1/audio/speech', {method: 'POST', body: JSON.stringify({input: 'Your picture is ready.'})})
const wav = await answer.arrayBuffer()
```

**Without Pinokio:** `npm install && npm start`, with Node.js 20 or later.

## Licence

Apache-2.0, for this app and for the voice. Need a voice of your own? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=pinokio&utm_medium=listing).
