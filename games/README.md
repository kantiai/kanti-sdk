# Kanti Tiny for games

Your characters say any line you type. The engine and the voice take 254 KB and run on the player's device: no recordings, no server, no API key.

**[Hear it now](https://kantiai.com/?utm_source=github&utm_medium=listing)**: type a sentence and listen in your browser.

## Pick your engine

| I make games with | First step |
|---|---|
| [Godot 4.4+](https://github.com/kantiai/kanti-tts-godot) | Copy `addons/kanti` into your project, add `KantiSay` and call `speak` |
| [Unity 6](https://github.com/kantiai/kanti-tts-unity) | Install the package, add **Kanti Say** to a character and call `Speak` |
| [Unreal Engine 5](https://github.com/kantiai/kanti-tts-unreal) | Add one component to an Actor and connect **BeginPlay** to **Speak** |
| [GameMaker](https://github.com/kantiai/kanti-tts-gamemaker) | `kt_speak("The ferry leaves at six.");` for the HTML5 target |
| [RPG Maker MZ](https://github.com/kantiai/kanti-tts-rpgmaker) | Turn on one plugin: every Show Text message is spoken |
| [Ren'Py 8](https://github.com/kantiai/kanti-tts-renpy) | One line in `script.rpy`: every character speaks |
| [Construct 3](https://github.com/kantiai/kanti-tts-construct), [GDevelop](https://github.com/kantiai/kanti-tts-gdevelop) | Add the addon and use the action **Speak** |
| [LÖVE](https://github.com/kantiai/kanti-tts-love), [Defold](https://github.com/kantiai/kanti-tts-defold), [Solar2D](https://github.com/kantiai/kanti-tts-solar2d) | One folder, library or plugin in Lua |
| [pygame](https://github.com/kantiai/kanti-tts-pygame) | `captain = KantiSay()` and one call per frame |
| [Bevy](https://github.com/kantiai/bevy_kanti_tts) | `commands.spawn(Say::new("The ferry leaves at six."));` |
| [raylib](https://github.com/kantiai/raylib-kanti), [SDL3](https://github.com/kantiai/sdl3-kanti) | One header and one C file |
| [MonoGame](https://github.com/kantiai/kanti-tts-monogame), [libGDX](https://github.com/kantiai/kanti-tts-libgdx), [Haxe, OpenFL and HaxeFlixel](https://github.com/kantiai/kanti-tts-haxe) | One package, one object |
| [Phaser](phaser/README.md), [PlayCanvas](playcanvas/README.md), [Cocos Creator](https://github.com/kantiai/kanti-tts-cocos) | One script for web games |
| [Roblox](https://github.com/kantiai/kanti-tts-roblox), [Fortnite islands](https://github.com/kantiai/kanti-tts-uefn), [Garry's Mod](https://github.com/kantiai/kanti-tts-gmod) | Paste a script, get voice lines, a mouth track and a player |
| [Minecraft Fabric](https://github.com/kantiai/kanti-tts-fabric) | A client library for your mod |

## Bake a whole script

The [Voice Line Baker](https://github.com/kantiai/kanti-tts-baker) turns a script into named WAV files with a mouth track, for any engine. Paste it in the browser, or use the command with Node 22:

```csv
character,text
Mira,"Captain, the light is out."
Theo,Take the north path.
```

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/games
baker/kanti-lines script.csv out/
```

## For all engines

One English voice, 16-bit mono at 24000 Hz. The loudness runs from 0 to 1: put it on a mouth scale or a blend shape. The default seed is 0x5EED1234; another number gives a line another reading.

The C99 source is in `engine`. To refresh it from a Kanti Tiny checkout with SHA256SUMS run `engine/sync.sh /path/to/kanti-tts`. Compile with `-ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"'`. The web targets use one kanti-tts npm worker, see [web](web/README.md).

`python3 stores/repos.py OUT` makes the repositories above from these folders, `python3 package.py` makes the downloads.

Kanti Tiny uses [Apache-2.0](LICENSE). Keep [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with every copy.
