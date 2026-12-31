# Kanti for LocalAI

**Your LocalAI server can talk, without another model download.** One small program adds an English voice to LocalAI. The whole voice is 254 KB, runs on the processor and leaves the graphics card to your language model.

[![Hello from your own server, says a small orange face](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/localai/assets/card.png)](https://kantiai.com/?utm_source=localai&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=localai&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Start

You need LocalAI and Python 3.10 or newer.

```sh
git clone --depth 1 https://github.com/kantiai/kanti-sdk
cd kanti-sdk/integrations/localai
pip install kanti-tts grpcio-tools
mkdir -p models && cp kanti-tiny.yaml models/
local-ai run --models-path models --external-grpc-backends "kanti:$PWD/kanti-backend"
```

## Speak

```sh
curl http://localhost:8080/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"model": "kanti-tiny", "input": "Hello from your own server!"}' \
  -o hello.wav
```

Every program that knows the OpenAI speech address can use it: set the address to `http://localhost:8080/v1` and the model to `kanti-tiny`.

The voice speaks English only. The same sentence always sounds the same.

## Check

`python3 test/test_localai.py http://localhost:8080` speaks 50 reference sentences through your LocalAI and compares every sample.

## License

Apache-2.0
