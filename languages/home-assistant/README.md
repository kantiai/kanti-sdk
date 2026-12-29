# Kanti Tiny for Home Assistant (Wyoming Protocol)

This is a local Wyoming server for Kanti Tiny. It listens on port `10200` and uses only the Python standard library and `libkanti`. Home Assistant connects to it through its built-in Wyoming Protocol integration.

## Install and run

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
