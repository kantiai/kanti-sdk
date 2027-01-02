"""Makes one folder per game toolkit, each a complete repository of its own, from this SDK.

Usage, in the games folder: python3 stores/repos.py OUT [NAME ...]
stores/publish.py puts them on GitHub."""
import shutil, subprocess, sys
from pathlib import Path
from zipfile import ZipFile

games = Path(__file__).resolve().parent.parent
LEGAL = "LICENSE NOTICE CMUDICT-LICENSE".split()
ENGINE = "g2p.c g2p.h g2p_ctx.h g2p_ctx_data.h g2p_norm.h g2p_words.h g2p_words_data.h kt.c kt.h kt_fast.inc kt_math.inc kt_p4.inc kt_simd.inc kt_weights.h".split()
SITE = "https://kantiai.com/?utm_source=github&utm_medium=listing"
VOICE = "text-to-speech tts speech voice offline game-development gamedev".split()

# folder: repository, description, topics, headline, line below it, code for the picture
REPOS = {
    "bevy": ("bevy_kanti_tts", "Text to speech for Bevy: spawn Say and your NPC talks. A small English voice, offline, no API key",
        "bevy bevy-plugin rust npc lip-sync", "Your Bevy NPC can talk", "Spawn Say on an entity and it speaks.", 'commands.spawn(<b>Say::new</b>(\n  "The ferry leaves at six."\n));'),
    "pygame": ("kanti-tts-pygame", "Your pygame characters can talk: text to speech in one object, with a mouth level. Offline, no API key",
        "pygame pygame-ce python npc lip-sync", "Your pygame characters can talk", "One object, one call per frame.", 'captain = <b>KantiSay</b>()\ncaptain.<b>speak</b>("The ferry leaves at six.")\n# each frame\ncaptain.update()'),
    "raylib": ("raylib-kanti", "Text to speech for raylib: text goes in, a Wave comes out. One header, one C file, offline, no API key",
        "raylib c header-only npc lip-sync", "Your raylib game can talk", "Text goes in, a normal raylib Wave comes out.", 'Wave wave = <b>LoadWaveKanti</b>(\n  "The ferry leaves at six.", 0);\nPlaySound(LoadSoundFromWave(wave));'),
    "sdl3": ("sdl3-kanti", "Text to speech for SDL3 in one call: one header, one C file, a small English voice. Offline, no API key",
        "sdl3 sdl c cpp npc", "Speech for SDL3 in one call", "One header, one C file.", 'voice = Kanti_OpenVoice();\n<b>Kanti_Say</b>(voice,\n  "The ferry leaves at six.", 0);'),
    "love": ("kanti-tts-love", "Your LÖVE characters can talk: text to speech for LÖVE 11 in one folder, with a mouth level. Offline, no API key",
        "love2d love lua luajit npc lip-sync", "Your LÖVE characters can talk", "Copy one folder. He says any line you type.", 'local kanti = require("kanti")\nlocal captain = kanti.newVoice()\ncaptain:<b>speak</b>("The ferry leaves at six.")'),
    "libgdx": ("kanti-tts-libgdx", "Your libGDX characters can talk: text to speech for desktop games, with a mouth level. Offline, no API key",
        "libgdx java kotlin npc lip-sync", "Your libGDX characters can talk", "One object, one call per frame.", 'captain = new <b>KantiVoice</b>();\ncaptain.<b>speak</b>("The ferry leaves at six.");\n// in render()\nfloat mouth = captain.update();'),
    "haxe": ("kanti-tts-haxe", "Text to speech for Haxe, OpenFL and HaxeFlixel: a small English voice for C++ and HTML5. Offline, no API key",
        "haxe openfl haxeflixel haxelib npc", "Your Haxe game can talk", "For HaxeFlixel, OpenFL and plain C++.", 'KantiSound.<b>make</b>(\n  "The ferry leaves at six.",\n  (sound, wav) -> sound.play());'),
    "monogame": ("kanti-tts-monogame", "Your MonoGame characters can talk: text to speech in a NuGet package, with a mouth level. Offline, no API key",
        "monogame xna csharp dotnet npc lip-sync", "Your MonoGame characters can talk", "One object, one call per frame.", 'var captain = new <b>KantiVoice</b>();\ncaptain.<b>Speak</b>("The ferry leaves at six.");\n// in Update\ncaptain.Update();'),
    "gdevelop": ("kanti-tts-gdevelop", "Your GDevelop characters can talk: an extension with a Speak action and a mouth level. Offline, no API key",
        "gdevelop gdevelop-extension nocode npc lip-sync", "Your GDevelop characters can talk", "Add one extension and use the action Speak.", ""),
    "construct": ("kanti-tts-construct", "Your Construct 3 characters can talk: an addon with a Speak action and a mouth level. Offline, no API key",
        "construct3 construct-3 c3addon nocode npc lip-sync", "Your Construct 3 characters can talk", "Add one object and use the action Speak.", ""),
    "gamemaker": ("kanti-tts-gamemaker", "Your GameMaker characters can talk: a speech extension for the HTML5 target. Offline, no API key",
        "gamemaker gml gamemaker-extension npc lip-sync", "Your GameMaker characters can talk", "For the HTML5 target.", '<b>kt_speak</b>("The ferry leaves at six.");\n\n// Step\nimage_yscale = 0.1 + <b>kt_loudness</b>();'),
    "rpgmaker": ("kanti-tts-rpgmaker", "RPG Maker MZ plugin: every Show Text message is spoken in a small English voice. Offline, no API key",
        "rpg-maker rpgmaker-mz rpg-maker-mz-plugin visual-novel npc", "Every message in your RPG, spoken", "Turn on one plugin for RPG Maker MZ. No recording, no API key.", ""),
    "renpy": ("kanti-tts-renpy", "Voice a whole Ren'Py visual novel with one line: every character speaks, offline, no API key",
        "renpy visual-novel vtuber python lip-sync", "Voice your whole visual novel with one line", "Every character speaks. Offline, for Ren'Py 8.", 'define config.all_character_callbacks\n    = [ <b>kanti.talks</b> ]'),
    "cocos": ("kanti-tts-cocos", "Your Cocos Creator characters can talk: text to speech for web games. Offline, no API key",
        "cocos-creator cocos typescript npc lip-sync", "Your Cocos Creator characters can talk", "One script in your web game.", 'voice = Kanti.forNode(this.node)\nvoice.<b>speak</b>(\n  "The ferry leaves at six.")'),
    "solar2d": ("kanti-tts-solar2d", "Your Solar2D characters can talk: text to speech plugin in Lua. Offline, no API key",
        "solar2d coronasdk lua npc", "Your Solar2D characters can talk", "One plugin, any line you type.", 'local voice = require("voice")\nvoice.<b>speak</b>("The ferry leaves at six.",\n  function(v) mouth = v end)'),
    "roblox": ("kanti-tts-roblox", "Talking NPCs for Roblox: paste a script, get voice lines, a mouth track and the Luau player. No API key",
        "roblox luau roblox-studio npc lip-sync", "Talking NPCs for Roblox", "Paste a script. Get voice lines, a mouth track and the player.", 'play(1, npc.Head, function(level)\n  npc.Mouth.Size =\n    Vector3.new(1, 0.1 + <b>level</b>, 0.1)\nend)'),
    "uefn": ("kanti-tts-uefn", "Talking characters for Fortnite islands: paste a script, get voice lines, a mouth track and the Verse player",
        "uefn verse fortnite-creative npc lip-sync", "Talking characters for your island", "Paste a script. Get voice lines and the Verse player.", 'OnBegin&lt;override>()&lt;suspends>:void =\n    Lines.<b>PlayLine</b>(2)'),
    "gmod": ("kanti-tts-gmod", "Talking NPCs for Garry's Mod: write a script, get an addon with voice lines and a mouth track. No API key",
        "garrys-mod gmod glua npc lip-sync", "Talking NPCs for Garry's Mod", "Write a script, get an addon with voices.", '<b>KantiPlayLine</b>(1, function(level)\n    mouth = level\nend)'),
    "fabric": ("kanti-tts-fabric", "Speech for Minecraft mods: a Fabric library with a small English voice. Offline, no API key",
        "fabric-mod minecraft minecraft-mod java npc", "Speech for your Minecraft mod", "A client library for Fabric.", 'KantiMod.<b>speak</b>(\n  "The ferry leaves at six.");\n\nfloat jaw = KantiMod.mouth;'),
    "unreal": ("kanti-tts-unreal", "Text to speech plugin for Unreal Engine 5: a component with Speak and a mouth level. Offline, no API key",
        "unreal-engine unreal-engine-5 ue5 unreal-plugin npc lip-sync", "Your Unreal characters can talk", "Add one component and call Speak.", 'Voice-><b>Speak</b>(\n  TEXT("The ferry leaves at six."));'),
    "baker": ("kanti-tts-baker", "Voice Line Baker: paste a game script, download named WAV files with a mouth track. In your browser, no upload",
        "voice-over dialogue wav lip-sync indie-game game-tools", "Paste a script. Download the voices.", "Named WAV files with matched loudness and a mouth track.", 'Mira: Captain, the light is out.\nTheo: Take the north path.\nMira: Wait for my signal.'),
}
SPLIT = {"raylib", "sdl3"}  # C libraries: the engine goes into kanti/
WAVS = {"roblox", "uefn", "gmod"}  # made from the voice line baker
SDK_ONLY = {"roblox", "uefn", "gmod", "solar2d", "fabric"}  # their checks need the rest of the SDK

def copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, target)

def tracked(folder):
    return [Path(p) for p in subprocess.check_output(["git", "ls-files", "-z", folder], cwd=games, text=True).split("\0") if p]

def make(name, out):
    repo = out / REPOS[name][0]
    shutil.rmtree(repo, ignore_errors=True)
    if name == "unreal":  # the plugin folder itself, with its libraries
        repo.mkdir(parents=True)
        with ZipFile(games / "unreal/kanti-tts.zip") as z:
            for item in z.namelist():
                if not item.endswith("/"):
                    target = repo / Path(item).relative_to("Kanti")
                    target.parent.mkdir(parents=True, exist_ok=True); target.write_bytes(z.read(item))
    else:
        for path in tracked(name):
            copy(games / path, repo / path.relative_to(name))
    if name in SDK_ONLY: shutil.rmtree(repo / "test")
    (repo / "test/schema.sh").unlink(missing_ok=True)
    for item in LEGAL: copy(games / item, repo / item)
    if (games / f"stores/previews/{name}.png").exists(): copy(games / f"stores/previews/{name}.png", repo / "preview.png")
    if name not in SDK_ONLY | {"unreal", "bevy", "baker"}:
        for item in ["sentences.txt", "expected.txt"]: copy(games / "test" / item, repo / "test" / item)
    if name in SPLIT:
        for item in ENGINE: copy(games / "engine" / item, repo / "kanti" / item)
        for item in ["kanti.c", "voice.c", "kanti.hpp"]: copy(games / "native" / item, repo / "kanti" / item)
        copy(games / "native/proof.hpp", repo / "test/proof.hpp")
        change(repo, "../../native/proof.hpp", "proof.hpp"); change(repo, "../native/kanti.hpp", "kanti/kanti.hpp")
    if name == "haxe":
        for item in ENGINE: copy(games / "engine" / item, repo / "engine" / item)
        copy(games / "native/voice.c", repo / "engine/voice.c")
        sys.path.insert(0, str(games / "web"))
        from bundle import bundle
        (repo / "src/kanti/kanti-web.js").write_text(bundle())
    if name == "renpy":
        for item in ["kanti.dll", "libkanti.dylib", "libkanti.so"]: copy(games / "native/bin" / item, repo / "kanti/bin" / item)
        for item in LEGAL: copy(games / item, repo / "kanti" / item)
    if name == "love":
        for item in ["kanti.dll", "libkanti.dylib", "libkanti.so"]: copy(games / "native/bin" / item, repo / "kanti/bin" / item)
        for item in LEGAL: copy(games / item, repo / "kanti" / item)
    if name in WAVS:
        copy(games / "baker/kanti-lines.html", repo / "voice-line-baker.html")
    if name == "baker":
        for path in list(repo.iterdir()):  # only the page and its papers
            if path.name not in LEGAL + ["README.md", "preview.png", "example"]: shutil.rmtree(path) if path.is_dir() else path.unlink()
        copy(games / "baker/kanti-lines.html", repo / "index.html")
    if name in {"rpgmaker", "gamemaker", "cocos", "gdevelop", "construct"}:
        for item in ["header.js", "entry.js"]: (repo / item).unlink(missing_ok=True)
        web_test(repo, name)
    return repo

def change(repo, old, new):
    for path in repo.rglob("*"):
        if path.is_file() and path.suffix in {".hpp", ".cpp", ".c", ".h", ".sh", ".py"}:
            text = path.read_text()
            if old in text: path.write_text(text.replace(old, new))

def web_test(repo, name):
    """The check of the shipped script, without the rest of the SDK."""
    proof = (games / "web/proof.py").read_text()
    proof = proof.replace("for name in sys.argv[1:]:", f"for name in ['{name}']:").replace(f"'{name}/", "'").replace(f"Path(name+'/KantiTiny.js')", "Path('KantiTiny.js')")
    (repo / "test/proof.py").write_text('"""Speaks 50 sentences in Chromium with the shipped script and compares every sample. Needs playwright. Run it in this repository."""\n' + proof)
    (repo / "test/run.sh").write_text('#!/bin/sh\nset -eu\ncd "$(dirname "$0")/.."\npython3 test/proof.py\n')
    for path in list(repo.glob("test/*.py")) + list(repo.glob("example/*.py")):
        text = path.read_text().replace(f'"{name}/', '"').replace(f"'{name}/", "'").replace(f"python3 {name}/", "python3 ").replace("Run it in the games folder", "Run it in this repository").replace(", in the games folder", ", in this repository")
        path.write_text(text)

if __name__ == "__main__":
    out = Path(sys.argv[1]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[2:] or REPOS:
        repo = make(name, out)
        files = [p for p in repo.rglob("*") if p.is_file()]
        print(f"{repo.name}: {len(files)} files, {sum(p.stat().st_size for p in files) // 1024} KB")
