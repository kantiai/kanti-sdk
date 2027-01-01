# Kanti TTS in Docker

**A small English voice that speaks offline, 251 KB.** This image is a local text to speech (TTS) server with the same request as the OpenAI speech endpoint, so Open WebUI and other apps can use it without any change. No API key.

[Hear it at kantiai.com](https://kantiai.com/?utm_source=ghcr&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Run

```sh
docker run --rm -p 127.0.0.1:8080:8080 ghcr.io/kantiai/kanti-tts
```

Open `http://127.0.0.1:8080` to type a sentence and hear it. On Umbrel, CasaOS or Unraid, [install it from here](https://github.com/kantiai/home-server-apps).

It holds one static binary (`kanti-server`), `LICENSE`, `NOTICE` and `CMUDICT-LICENSE`, and nothing else. It is built for `linux/amd64`, `linux/arm64` and `linux/arm/v7`.

## Example

```sh
curl -sS -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"input":"Your coffee is ready.","response_format":"wav"}' \
  --output kanti.wav
```

## Build the image from source

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
docker build -f languages/docker/Dockerfile -t kanti-server languages
```

With Compose, run `docker compose -f languages/docker/docker-compose.yml up`.

## Static musl binary build (with Zig)

```sh
./languages/docker/build-musl.sh
```

## Licence

Apache-2.0. `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` are copied into the image root.
