"""Check downloads as a consumer, including a CLI run outside the source tree."""
from pathlib import Path
import subprocess
import json,tarfile,zipfile,tempfile
dist=Path('dist').resolve()
assets=list(dist.glob('*.zip'))
assert len(assets)==26,len(assets)
for file in assets:
    with zipfile.ZipFile(file) as z:
        names=z.namelist()
        assert not any('..' in Path(n).parts or n.startswith('/') for n in names)
        for key in ['LICENSE','NOTICE','CMUDICT-LICENSE']:
            members=[n for n in names if Path(n).name==key]
            assert members and all(z.read(m).startswith(Path(key).read_bytes()) for m in members),(file,key)
        assert any(Path(s).name=='README.md' for s in names),file
        if file.stem not in ['kanti-tts-games','kanti-tts-defold','kanti-tts-unreal']:
            assert 'README.md' in names,file
        assert all('Library/' not in s and '.godot/' not in s and '/build/' not in s for s in names)
with zipfile.ZipFile(dist/'kanti-tts-godot.zip') as z:
    assert 'addons/kanti/KantiSay.gd' in z.namelist()
    for s in z.read('addons/kanti/kanti.gdextension').decode().splitlines():
        if 'res://' in s: assert s.split('res://')[1].strip('"') in z.namelist()
with tarfile.open('unity/kanti-tts.unitypackage') as z:
    entries={z.extractfile(m).read().decode():m.name.split('/')[0] for m in z if m.name.endswith('/pathname')}
    for key,guid in entries.items():
        original=Path('unity')/key
        if original.is_file():assert z.extractfile(guid+'/asset').read()==original.read_bytes(),key
        assert guid in z.extractfile(guid+'/asset.meta').read().decode()
    for name in ['NOTICE','LICENSE','CMUDICT-LICENSE','Example/Guide.unity','Runtime/Plugins/WebGL/Kanti.jslib']:
        assert 'Assets/KantiTiny/'+name in entries
with tarfile.open('unity/com.kantiai.kanti-tts-1.0.0.tgz') as z:
    for f in Path('unity/Assets/KantiTiny').rglob('*'):
        if f.is_file():assert z.extractfile('package/'+str(f.relative_to('unity/Assets/KantiTiny'))).read()==f.read_bytes()
for name in ['fabric','libgdx']:
    with zipfile.ZipFile(name+'/kanti-tts.jar') as jar:
        assert {'native/libkantijni.dylib','native/kantijni.dll','native/libkantijni.so'}<=set(jar.namelist())
        assert {'NOTICE','LICENSE','CMUDICT-LICENSE','io/kantiai/Voice.class'}<=set(jar.namelist())
with tempfile.TemporaryDirectory() as d:
    zipfile.ZipFile(dist/'kanti-tts-baker.zip').extractall(d)
    subprocess.run(['node','baker/kanti-lines','baker/example/script.csv','out'],cwd=d,check=True)
    manifest=json.loads(Path(d,'out/lines.json').read_text())
    assert len(manifest['lines'])==3
    for row in manifest['lines']:
        for clip in row['files']:
            assert Path(d,'out',clip['name']).stat().st_size==44+2*clip['samples']
print('26 zip layouts and notices, Unity archives, JARs, extracted CLI passed')

with zipfile.ZipFile(dist/'kanti-tts-games.zip') as z:
    tracked=set(subprocess.check_output(['git','ls-files','-z']).decode().strip('\0').split('\0'))
    tracked-={'character.css','character.js'}
    assert set(z.namelist())=={'kanti-tts/'+name for name in tracked}
    for path in tracked:
        assert z.read('kanti-tts/'+path)==Path(path).read_bytes(),path
    assert z.getinfo('kanti-tts/baker/kanti-lines').external_attr >> 16 & 0o111
    print('Complete SDK matches',len(tracked),'tracked files')
with zipfile.ZipFile(dist/'kanti-tts-unreal.zip') as z:
    for target in ['Config','Content','Source','Resources']:
        assert any(n.startswith('Kanti/'+target+'/') for n in z.namelist())
    for f in ['kt.c','g2p.c']:
        assert z.read('Kanti/Source/ThirdParty/KantiSource/engine/'+f)==Path('engine',f).read_bytes()
print('Fab directory structure and C source match')
