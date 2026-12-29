# Kanti Tiny for games

Kanti Tiny gives your characters an English voice. The engine and the voice take 254 KB and run on the player's device, so there is no server and no API key.

Clone the repository and open the guide for your engine. The commands in the guides run from this `games` folder.

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/games
```

## Start with a character

|I use|First line|
|---|---|
|[Godot 4.4+](godot/README.md)|Copy addons/kanti into your project. Add KantiSay and call `speak("Hello, captain.")`.|
|[Unity 6](unity/README.md)|Import `unity/kanti-tts.unitypackage`. Open Example/Guide or add KantiSay to a GameObject. Call `await voice.Speak("Hello, captain.");`.|
|[Unreal Engine 5](unreal/README.md)|Add Kanti Component to an Actor. Connect BeginPlay to Speak. Bind Loudness to a mouth morph target.|
|[Roblox](roblox/README.md) and [UEFN](uefn/README.md)|Open [the voice line baker](baker/kanti-lines.html) locally. Paste a script. Import the WAVs and use the included Luau or Verse player.|
|[Garry's Mod](gmod/README.md)|Use the baker and export the addon with 44.1 kHz WAVs.|

## Bake a whole script

Save this as script.csv. Use one character name per row. Quotes keep commas inside dialogue.

```csv
character,text
Mira,"Captain, the light is out."
Theo,Take the north path.
```

Run `baker/kanti-lines script.csv out/` with Node 22, or drop the file onto [the offline page](baker/kanti-lines.html). Each line gets a stable number, a name, matched voice levels and a mouth animation track. All characters use Kanti Tiny. See [the baker guide](baker/README.md).

## More engines

|Platform|Integration|
|---|---|
|[GameMaker](gamemaker/README.md), [Construct 3](construct/README.md), [GDevelop](gdevelop/README.md)|HTML5 extension, addon and event actions|
|[RPG Maker MZ](rpgmaker/README.md), [Cocos Creator](cocos/README.md), [Phaser](phaser/README.md), [PlayCanvas](playcanvas/README.md)|Local WebAssembly worker and mouth events|
|[Solar2D](solar2d/README.md), [LÖVE](love/README.md), [Defold](defold/README.md)|Lua plug-ins and native extension|
|[Ren'Py](renpy/README.md), [pygame](pygame/README.md)|Python futures, WAV playback and mouth levels|
|[Bevy](bevy/README.md), [raylib](raylib/README.md), [SDL3](sdl3/README.md)|Rust or C++ worker and frame updates|
|[MonoGame](monogame/README.md), [libGDX](libgdx/README.md), [Minecraft Fabric](fabric/README.md)|Desktop C# and Java adapters|

## Audio and source

The default seed is 0x5EED1234. Say returns samples or a WAV. Stream sends signed 16-bit mono blocks at 24000 Hz. Speak plays the audio in the host. Feed loudness, from zero to one, into a mouth scale or a blend shape. Keep UI changes on your game thread. See each guide for the callback thread and host API.

The C99 source is in engine. To refresh it from a Kanti Tiny checkout with SHA256SUMS run `engine/sync.sh /path/to/kanti-tts`. Compile with `-ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"'`. The web targets use one kanti-tts npm worker. See [web](web/README.md). Build release archives with `python3 package.py` after committing the source and platform builds.

Kanti Tiny uses [Apache-2.0](LICENSE). Keep [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with every copy.
