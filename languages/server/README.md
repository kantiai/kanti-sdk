# kanti-server (Local HTTP Speech Server)

English text to speech in 254 KB, engine included.

Single-binary C99 HTTP/1.1 server exposing the OpenAI-compatible `POST /v1/audio/speech` endpoint. Binds to `127.0.0.1:8080` by default, supports WAV and raw 24 kHz mono s16le PCM, and streams chunked responses directly from `kanti_stream`.

## Build and run

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
make -C languages/server
./languages/server/kanti-server --host 127.0.0.1 --port 8080
```

Open `http://127.0.0.1:8080` in a browser to type a sentence and hear it.

## Example

```sh
curl -sS -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"model":"kanti-tiny","voice":"kanti-tiny","input":"Your coffee is ready.","response_format":"wav"}' \
  --output kanti.wav
```

For streaming PCM chunks:

```sh
curl -sS -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"input":"Your coffee is ready.","response_format":"pcm","stream":true}' \
  --output speech.pcm
```

## Use it with Open WebUI

Open WebUI can already talk to any server with the OpenAI speech endpoint, so no change to Open WebUI is needed. Its own server often uses port 8080, so start Kanti on another one:

```sh
./languages/server/kanti-server --host 127.0.0.1 --port 18080
```

In Open WebUI, open **Admin Panel > Settings > Audio** and set these under **Text-to-Speech**:

| Setting | Value |
|---|---|
| Text-to-Speech Engine | OpenAI |
| API Base URL | `http://127.0.0.1:18080/v1` |
| API Key | any text, for example `kanti` |
| TTS Model | `kanti-tiny` |
| TTS Voice | `kanti-tiny` |

Save, then press **Read Aloud** under an answer. Kanti speaks English only.

If Open WebUI runs in Docker on macOS or Windows, start Kanti with `--host 0.0.0.0` and use `http://host.docker.internal:18080/v1`. The server has no password, so keep it behind your firewall.

## Endpoints

- `POST /v1/audio/speech`: JSON body `{ "input": "...", "response_format": "wav" | "pcm", "stream": true | false, "seed": 1592594996 }`.
- `GET /`: the page for the browser.
- `GET /health`: returns voice name, sample rate (`24000`), and version.
- `GET /v1/models`: returns `kanti-tiny`.

## Test

```sh
make -C languages/server test
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
