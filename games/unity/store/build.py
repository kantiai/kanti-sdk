"""Makes the Asset Store version of the package: out/Assets/KantiTiny and KantiTiny-AssetStore.unitypackage.

Same code and voice as the open source package. Only the licence files and the README differ.
Run from games/unity: python3 store/build.py OUT_FOLDER
"""
import io, re, shutil, sys, tarfile
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent)); sys.path.insert(0, str(HERE))
import archive, scene
scene.materials(); scene.scene()
source, out = HERE.parent/'Assets/KantiTiny', Path(sys.argv[1])
root = out/'Assets/KantiTiny'
if root.exists(): shutil.rmtree(root)
drop = {'LICENSE', 'NOTICE', 'CMUDICT-LICENSE', 'package.json', 'README.md', 'Third-Party Notices.txt', '.DS_Store'}
shutil.copytree(source, root, ignore=lambda d, names: [n for n in names if n in drop or n.removesuffix('.meta') in drop])
for f in (HERE/'files').iterdir(): shutil.copy(f, root/f.name)
archive.base, archive.root = out, root
target = out/'KantiTiny-AssetStore.unitypackage'
guids = {}
with tarfile.open(target, 'w:gz', format=tarfile.USTAR_FORMAT) as package:
    for p in [root, *sorted(root.rglob('*'))]:
        if p.suffix == '.meta': continue
        m = archive.meta(p)
        key = re.search(r'^guid: (\w{32})$', m.read_text(), re.M).group(1)
        assert key not in guids, (p, guids.get(key)); guids[key] = p
        if p.is_file(): package.add(p, key+'/asset', filter=archive.anonymous)
        package.add(m, key+'/asset.meta', filter=archive.anonymous)
        data = p.relative_to(out).as_posix().encode()
        info = archive.anonymous(tarfile.TarInfo(key+'/pathname')); info.size = len(data)
        package.addfile(info, io.BytesIO(data))

# Checks against the submission guidelines that need no editor.
files = [p for p in root.rglob('*') if p.is_file() and p.suffix != '.meta']
for m in root.rglob('*.meta'): assert m.with_suffix('').exists(), f'meta without a file: {m}'
for p in files:
    assert len(p.relative_to(out).as_posix()) < 150 and p.suffix.lower() not in {'.exe', '.apk', '.zip', '.unitypackage'}, p
    raw = p.read_bytes()
    assert b'/Volumes/' not in raw and b'/Users/' not in raw, f'build path in {p}'
    if p.suffix not in {'.so', '.dll', '.bundle'}: assert b'apache' not in raw.lower(), f'Apache licence text in {p}'
    if p.suffix == '.cs': assert re.search(rb'^namespace KantiTiny', raw, re.M), f'no namespace in {p}'
    if p.suffix in {'.unity', '.mat'}:
        for g in re.findall(rb'guid: (\w{32})', raw): assert g.decode() in guids or g == b'0000000000000000e000000000000000', (p, g)
ids = re.findall(r'^--- !u!\d+ &(\d+)$', (root/'Demo/KantiTinyDemo.unity').read_text(), re.M)
refs = set(re.findall(r'\{fileID: (\d+)\}', (root/'Demo/KantiTinyDemo.unity').read_text()))-{'0'}
assert len(ids) == len(set(ids)) and refs <= set(ids), refs-set(ids)
print(f'{len(guids)} assets, {target.stat().st_size/1e6:.2f} MB, checks passed: {target}')
