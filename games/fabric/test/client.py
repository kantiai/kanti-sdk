"""Starts the real Minecraft client with the real Fabric Loader and kanti-tts.jar, without a window and without sound.

Usage, in the games folder: python3 fabric/test/client.py FOLDER VERSION JAVA_HOME
Mojang's and Fabric's own servers give the files (about 100 MB, into FOLDER). Client mods start before the window,
and there the second mod, Check.java, tests the voice and ends the game."""
import json, os, platform, subprocess, sys, zipfile
from pathlib import Path
from urllib.request import Request, urlopen

folder, version, java = Path(sys.argv[1]).resolve(), sys.argv[2], Path(sys.argv[3])
OS = {"Darwin": "osx", "Linux": "linux", "Windows": "windows"}[platform.system()]
def get(url): return urlopen(Request(url, headers={"User-Agent": "kanti-check"}), timeout=120).read()
def keep(url, path):
    if not path.exists(): path.parent.mkdir(parents=True, exist_ok=True); path.write_bytes(get(url))
    return path

listing = json.loads(get("https://piston-meta.mojang.com/mc/game/version_manifest_v2.json"))
meta = json.loads(get(next(v["url"] for v in listing["versions"] if v["id"] == version)))
loader = json.loads(get(f"https://meta.fabricmc.net/v2/versions/loader/{version}"))[0]["loader"]["version"]
profile = json.loads(get(f"https://meta.fabricmc.net/v2/versions/loader/{version}/{loader}/profile/json"))
jars, names = [], set()
for item in profile["libraries"]:
    group, name, number = item["name"].split(":")[:3]
    path = f"{group.replace('.', '/')}/{name}/{number}/{name}-{number}.jar"
    names.add((group, name)); jars.append(keep(item["url"] + path, folder / "libraries" / path))
for item in meta["libraries"]:
    allowed = not item.get("rules") or any(r["action"] == "allow" and r.get("os", {}).get("name", OS) == OS for r in item["rules"])
    if allowed and "artifact" in item["downloads"] and tuple(item["name"].split(":")[:2]) not in names:
        jars.append(keep(item["downloads"]["artifact"]["url"], folder / "libraries" / item["downloads"]["artifact"]["path"]))
jars.append(keep(meta["downloads"]["client"]["url"], folder / f"versions/{version}.jar"))

game, work = folder / f"game-{version}", folder / "check"
(game / "mods").mkdir(parents=True, exist_ok=True); (work / "sound/META-INF/services").mkdir(parents=True, exist_ok=True); (work / "mod").mkdir(exist_ok=True)
(game / "mods/kanti-tts.jar").write_bytes(Path("fabric/kanti-tts.jar").read_bytes())
path = os.pathsep.join(map(str, jars + [Path("fabric/kanti-tts.jar").resolve()]))
subprocess.run([java / "bin/javac", "--release", "17", "-nowarn", "-cp", path, "-d", work / "sound", "fabric/test/Silent.java"], check=True)
subprocess.run([java / "bin/javac", "--release", "17", "-nowarn", "-cp", path + os.pathsep + str(work / "sound"), "-d", work / "mod", "fabric/test/Check.java"], check=True)
(work / "sound/META-INF/services/javax.sound.sampled.spi.MixerProvider").write_text("Silent\n")
with zipfile.ZipFile(game / "mods/check.jar", "w") as z:
    for file in (work / "mod").glob("*.class"): z.write(file, file.name)
    z.writestr("fabric.mod.json", json.dumps({"schemaVersion": 1, "id": "z_check", "version": "1", "environment": "client", "entrypoints": {"client": ["Check"]}, "depends": {"kanti_tts": "*"}}))
done = subprocess.run([java / "bin/java", "-Djavax.sound.sampled.SourceDataLine=Silent", "-Dkanti.greeting=Welcome aboard. The ferry leaves at six.", f"-Dkanti.data={Path('test').resolve()}",
    "-cp", os.pathsep.join(map(str, jars + [work / "sound"])), profile["mainClass"], "--username", "Player", "--version", version, "--gameDir", game, "--assetsDir", folder / "assets",
    "--assetIndex", meta["assetIndex"]["id"], "--uuid", "0" * 32, "--accessToken", "0", "--userType", "legacy"], cwd=game, capture_output=True, text=True, timeout=600)
print("\n".join(line for line in done.stdout.splitlines() if "50/50" in line) or (done.stdout + done.stderr)[-4000:])
sys.exit(done.returncode)
