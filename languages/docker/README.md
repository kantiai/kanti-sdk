# Kanti Tiny Docker Image (`FROM scratch`)

This image holds `kanti-server`, a local speech server with the engine and the voice in one static binary. An Alpine stage compiles it, and the final `FROM scratch` image contains only the binary plus `LICENSE`, `NOTICE` and `CMUDICT-LICENSE`.

## Build and run

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
docker build -f languages/docker/Dockerfile -t kanti-server languages
docker run --rm -p 127.0.0.1:8080:8080 kanti-server
```

With Compose, run `docker compose -f languages/docker/docker-compose.yml up`.

## Example

```sh
curl -sS -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"input":"Your coffee is ready.","response_format":"wav"}' \
  --output kanti.wav
```

## Static musl binary build (with Zig)

```sh
./languages/docker/build-musl.sh
```

## Licence

Apache-2.0. `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` are copied into the image root.
