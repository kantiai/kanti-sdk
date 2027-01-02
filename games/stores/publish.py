"""Puts the repositories made by repos.py on GitHub.

python3 stores/publish.py FOLDER prepare            one clean commit and the tag v1.1.0 in every folder
python3 stores/publish.py FOLDER push NAME ...      create, push, topics, tag and release of these repositories
python3 stores/publish.py FOLDER check NAME ...     reads the public pages without a sign-in

KANTI_SCAN is a program that gets a folder of repositories and prints private traces. Nothing is pushed without it."""
import os, subprocess, sys, tempfile
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import urlopen
from repos import REPOS, VOICE

ORG, TAG = "kantiai", "v1.1.0"
HOME = "https://kantiai.com/?utm_source=github&utm_medium=listing"
NOTES = "A small English voice that speaks offline, 254 KB. Hear it: " + HOME
FILES = {  # attached to the release, for people who look for a download
    "kanti-tts-construct": ["kanti-tts.c3addon", "example/captain.c3p"], "kanti-tts-gdevelop": ["KantiTiny.json"],
    "kanti-tts-rpgmaker": ["KantiTiny.js"], "kanti-tts-fabric": ["kanti-tts.jar"], "kanti-tts-baker": ["index.html"],
    "kanti-tts-roblox": ["voice-line-baker.html"], "kanti-tts-uefn": ["voice-line-baker.html"]}
FIRST = {  # an address that must answer before the page is true
    "kanti-tts-pygame": "https://pypi.org/pypi/kanti-tts-pygame/json",
    "kanti-tts-monogame": "https://api.nuget.org/v3-flatcontainer/kanti.monogame/index.json"}
NAMES = {repo: (text, VOICE + topics.split()) for repo, text, topics, *_ in REPOS.values()}
who = dict(os.environ, GIT_AUTHOR_NAME="Kanti AI", GIT_AUTHOR_EMAIL="desk@kantiai.com", GIT_COMMITTER_NAME="Kanti AI", GIT_COMMITTER_EMAIL="desk@kantiai.com")

def run(folder, *command, ok=True):
    done = subprocess.run(command, cwd=folder, env=who, capture_output=True, text=True)
    if ok and done.returncode: sys.exit(f"{folder.name}: {' '.join(command)}\n{done.stdout}{done.stderr}")
    return done

def answers(address):
    try: return urlopen(address, timeout=30).status == 200
    except HTTPError: return False

def prepare(folder):
    if not (folder / ".git").exists(): run(folder, "git", "init", "-q", "-b", "main")
    run(folder, "git", "add", "-A")
    if run(folder, "git", "status", "--porcelain").stdout: run(folder, "git", "commit", "-q", "-m", NAMES[folder.name][0])
    run(folder, "git", "tag", "-f", TAG)
    print(folder.name, run(folder, "git", "log", "-1", "--format=%h %an <%ae>").stdout.strip())

def scan(folder):
    with tempfile.TemporaryDirectory(dir=folder.parent.parent) as only:
        os.symlink(folder, Path(only) / folder.name)
        text = subprocess.run([sys.executable, "-I", os.environ["KANTI_SCAN"], only], capture_output=True, text=True).stdout
    count, _, found = text.partition("blobs ")[2].partition("\n")
    if not count.isdigit() or int(count) < 5 or found.strip() or "unreadable" in text: sys.exit(f"{folder.name}: not pushed\n{text}")
    print(folder.name, "scanned files:", count)

def push(folder):
    name = folder.name; text, topics = NAMES[name]; repo = f"{ORG}/{name}"
    if name in FIRST and not answers(FIRST[name]): sys.exit(f"{name}: first publish {FIRST[name]}")
    scan(folder)
    if run(folder, "gh", "api", f"repos/{repo}", ok=False).returncode:
        run(folder, "gh", "repo", "create", repo, "--public", "--description", text, "--homepage", HOME, "--disable-wiki")
    if not run(folder, "git", "remote").stdout.strip(): run(folder, "git", "remote", "add", "origin", f"https://github.com/{repo}.git")
    run(folder, "git", "push", "-q", "-u", "origin", "main", TAG)
    run(folder, "gh", "repo", "edit", repo, *[part for topic in topics for part in ("--add-topic", topic)])
    if run(folder, "gh", "release", "view", TAG, "-R", repo, ok=False).returncode:
        run(folder, "gh", "release", "create", TAG, *FILES.get(name, []), "-R", repo, "--title", REPOS_TITLE[name], "--notes", NOTES)
    if name == "kanti-tts-baker" and run(folder, "gh", "api", f"repos/{repo}/pages", ok=False).returncode:
        run(folder, "gh", "api", "-X", "POST", f"repos/{repo}/pages", "-f", "source[branch]=main", "-f", "source[path]=/")
    print("https://github.com/" + repo)

def check(folder):
    pages = [f"https://github.com/{ORG}/{folder.name}", f"https://raw.githubusercontent.com/{ORG}/{folder.name}/main/preview.png"]
    pages += [f"https://github.com/{ORG}/{folder.name}/releases/download/{TAG}/{Path(f).name}" for f in FILES.get(folder.name, [])]
    if folder.name == "kanti-tts-baker": pages.append(f"https://{ORG}.github.io/{folder.name}/")
    for page in pages: print("open " if answers(page) else "CLOSED", page)

REPOS_TITLE = {repo: headline for repo, _, _, headline, *_ in REPOS.values()}
root = Path(sys.argv[1]).resolve()
for name in sys.argv[3:] or (NAMES if sys.argv[2] != "push" else sys.exit("push needs names")):
    {"prepare": prepare, "push": push, "check": check}[sys.argv[2]](root / name)
