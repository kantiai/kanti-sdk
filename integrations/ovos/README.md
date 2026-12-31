# ovos-tts-plugin-kanti

**A voice for OpenVoiceOS and Neon that fits in 254 KB.** It speaks English on the device itself. No cloud, no API key, and nothing to download after the install.

[![An OpenVoiceOS speaker says: your timer is done](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/ovos/assets/card.png)](https://kantiai.com/?utm_source=openvoiceos&utm_medium=listing)

[Type your own sentence and hear it](https://kantiai.com/?utm_source=openvoiceos&utm_medium=listing) · [Source](https://github.com/kantiai/kanti-sdk/tree/main/integrations/ovos) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

Run this in the Python environment of your assistant:

```sh
pip install ovos-tts-plugin-kanti
```

Put this in `mycroft.conf` and restart the audio service:

```json
{
  "tts": {
    "module": "ovos-tts-plugin-kanti"
  }
}
```

## Hear it first

```sh
python -m kanti_tts "Your timer is done." timer.wav
```

## Good to know

- 24 kHz mono WAV, English.
- `"ovos-tts-plugin-kanti": {"seed": 7}` under `tts` changes the delivery a little. The same text and seed always give the same audio.
- Works on 64-bit Linux on Intel, AMD and Arm, such as a Raspberry Pi 4 or 5 with a 64-bit system, and on macOS.
- Tested with ovos-plugin-manager 2.2.0.

Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=openvoiceos&utm_medium=listing).

## Licence

Apache-2.0, for this plugin and for the voice.
