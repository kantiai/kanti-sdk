# Kanti Tiny for raylib

Keep raylib, native and engine together. Include KantiRay.hpp. Open the audio device as in example/main.cpp. Create the speaker before your frame loop. Destroy it before closing audio.

```cpp
float mouth = 0;
kanti::Speaker npc;
npc.loudness = [&](float v){ mouth=v; };
npc.speak("Welcome back, captain.");
npc.update(); // call every frame
```

Use kanti::say(text) for a future of signed 16-bit samples, or kanti::stream(text, callback) for worker callbacks. Copy each block before returning. The sample rate is 24000. Optional seed defaults to 0x5EED1234. Empty text throws std::invalid_argument. Check future readiness before getting its result on the game thread.

Build with `sh native/objects.sh` and link native/build/libkanti.a with C++17 and raylib. See test/run.sh for exact flags.
