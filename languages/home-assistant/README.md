# Kanti TTS for Home Assistant (Wyoming)

**A small English voice that speaks offline, 251 KB.** Give Assist, timers and announcements a text to speech (TTS) voice that stays in your home. No cloud and no API key.

[Hear it at kantiai.com](https://kantiai.com/?utm_source=home-assistant&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

This is a Wyoming server. It listens on port `10200`, and Home Assistant connects to it through its built-in Wyoming Protocol integration.

## Home Assistant OS

Add [Kanti's app repository](https://github.com/kantiai/home-assistant-apps) and install **Kanti Text to Speech**.

## Run it with Docker

```sh
docker run -d --restart unless-stopped -p 10200:10200 ghcr.io/kantiai/kanti-tts-wyoming
```

The server has no password, so keep it on your own network.

## Run it from source

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
make -C languages/c
python3 languages/home-assistant/kanti_wyoming.py --host 127.0.0.1 --port 10200
```

Use `--host 0.0.0.0` if Home Assistant runs on another machine or in a container. The server has no password, so keep it on your own network.

In Home Assistant open **Settings > Devices & services > Add integration > Wyoming Protocol**, enter the host and port `10200`, and select `kanti-tiny` as the Assist voice.

## Example

```sh
python3 languages/home-assistant/example/client.py "Your coffee is ready." kanti.wav 10200
```

## Test

```sh
python3 languages/home-assistant/test/test_wyoming.py languages/home-assistant/kanti_wyoming.py languages/c/build/libkanti.dylib languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
