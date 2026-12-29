# Kanti Tiny for openFrameworks (`ofxKanti`)

This C++ addon for openFrameworks makes 24 kHz speech on a background thread and mixes the resampled audio into `audioOut()`.

## Install

Collect the addon and the C sources it compiles in one folder of your openFrameworks tree, and add `ofxKanti` to your project's `addons.make`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
OF=/path/to/openFrameworks/addons/ofxKanti
mkdir -p $OF/src $OF/libs/kanti/src $OF/libs/kanti/include
cp openframeworks/src/* $OF/src/
cp core/native/kanti_lib.c engine/kt.c engine/g2p.c $OF/libs/kanti/src/
cp core/native/kanti_lib.h engine/*.h engine/*.inc $OF/libs/kanti/include/
```

Add `-DKT_WEIGHTS='"kt_weights.h"' -ffp-contract=off -fno-fast-math` to `PROJECT_CFLAGS` in your project's `config.make`.

## Example

```cpp
ofxKanti kanti;
kanti.setup();
kanti.speakAsync("Installation scene started.");
// Inside audioOut(ofSoundBuffer &buf):
kanti.mixInto(buf.getBuffer().data(), buf.getNumFrames(), buf.getNumChannels(), buf.getSampleRate());
```

## Build from source

```sh
make -C openframeworks test
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
