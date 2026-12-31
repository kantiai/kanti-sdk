![Logo](admin/kanti-tts.png)

# Kanti text to speech

**Your home tells you what is going on.** Write a sentence into a state, and your server says it out loud. The whole English voice is 254 KB and runs on the server itself: no cloud, no API key, no monthly price.

[![The front door is open, says a small orange face](https://raw.githubusercontent.com/kantiai/ioBroker.kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=iobroker&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=iobroker&utm_medium=listing) · [Kanti AI](https://kantiai.com/?utm_source=iobroker&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Speak

Write English text to `kanti-tts.0.say`, for example from the JavaScript adapter:

```js
on({id: 'zigbee.0.front_door.opened', val: true}, () => {
  setState('kanti-tts.0.say', 'The front door is open.')
})
```

Sentences wait for each other, so two messages never talk over each other.

## Play it somewhere else

The last sentence is also a WAV file. Its address is in `kanti-tts.0.url`, for example `/kanti-tts.0.files/say.wav?1798730000000`. Put the address of your **web** adapter in front of it, such as `http://192.168.1.10:8082`, and give it to a network speaker, a tablet or a browser.

From a script you can also ask and wait for the file:

```js
sendTo('kanti-tts.0', 'say', {text: 'Dinner is ready.'}, answer => log(answer.url))
```

## Settings

| Setting | |
|---|---|
| Play through the speakers of the server | On by default. Linux uses `aplay` (package `alsa-utils`). |
| Seed | Changes the delivery a little. The same text and seed always sound the same. |

| State | |
|---|---|
| `say` | Text to say. Confirmed when it has been spoken. |
| `url` | Address of the last WAV file, 24 kHz mono |
| `info.connection` | The voice is ready |

The voice speaks English only.

## Changelog

### 1.0.0 (2026-12-31)

- First release

## License

Apache-2.0

Copyright (c) 2026 Kanti AI <desk@kantiai.com>
