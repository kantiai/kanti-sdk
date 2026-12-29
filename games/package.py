"""Assemble a local SDK and engine downloads from the committed file inventory."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo
import subprocess,hashlib,shutil
root=Path(__file__).resolve().parent
dist=root/'dist'
dist.mkdir(exist_ok=True)
files=[Path(f) for f in subprocess.check_output(['git','ls-files','-z'],cwd=root).decode().split('\0') if f and f not in {'character.css','character.js'}]
legal={Path(n) for n in ['NOTICE','CMUDICT-LICENSE','LICENSE']}
targets='godot unity unreal roblox uefn baker gamemaker solar2d defold construct gdevelop rpgmaker renpy cocos phaser playcanvas love bevy raylib sdl3 pygame monogame libgdx fabric gmod'.split()

def add(archive,f,path):
    entry=ZipInfo(path,(2026,12,29,0,0,0))
    entry.create_system=3
    entry.external_attr=(0o100755 if f.stat().st_mode & 0o111 else 0o100644)<<16
    archive.writestr(entry,f.read_bytes(),compress_type=ZIP_DEFLATED,compresslevel=7)

def package(name,pick,rename=str):
    out=dist/('kanti-tts-'+name+'.zip')
    picked={f for f in files if pick(f)}
    with ZipFile(out,'w',ZIP_DEFLATED,compresslevel=7) as archive:
        if name!='games' and not any(rename(f)=='README.md' for f in picked):
            add(archive,Path(name)/'README.md','README.md')
        for f in sorted(picked):
            if name!='games' and 'test' in f.parts:
                fixture = f in (Path('test/sentences.txt'), Path('test/expected.txt'))
                standalone = name in ('bevy','sdl3','raylib') and f.parts[0]==name
                if not (fixture or standalone):
                    continue
            add(archive,f,rename(f))
    with ZipFile(out) as archive:
        assert archive.testzip() is None
        paths=archive.namelist()
        assert len(set(paths))==len(paths)
        for item in legal:
            assert any(Path(s).name==item.name for s in paths),(name,item)
    print(name,out.stat().st_size)

def belongs(path,folders):
    return path.parts[0] in folders or path in legal
def build(name):
    if name=='godot':
        package(name,lambda f: f.parts[0]=='godot' and f.parts[1] not in {'test','src','build.sh','LISTING.md','.gitattributes'},lambda f:str(f.relative_to('godot')))
    elif name in ['unreal','defold']:
        out=dist/f'kanti-tts-{name}.zip'
        shutil.copyfile(Path(name)/'kanti-tts.zip',out)
        with ZipFile(out) as archive:
            assert archive.testzip() is None
            for item in legal:
                assert any(Path(s).name==item.name for s in archive.namelist())
        print(name,out.stat().st_size)
    elif name=='unity':
        package(name,lambda f:f in legal or (f.parts[0]=='unity' and
            (f.suffix in ['.unitypackage','.tgz'] or f==Path('unity/README.md'))),lambda f:f.name)
    elif name in ['roblox','uefn','baker','gmod']:
        package(name,lambda f:belongs(f,{'baker','roblox','uefn',name}) or str(f).startswith('web/npm/') or f in [Path('web/bundle.py'),Path('web/README.md')])
    elif name in ['bevy','raylib','sdl3']:
        package(name,lambda f:belongs(f,{name,'engine','test'}) or f in [Path('SHA256SUMS'),Path('native/objects.sh'),Path('native/voice.c'),Path('native/proof.hpp'),Path('native/kanti.hpp')])
    elif name in ['renpy','pygame','monogame','fabric','libgdx']:
        def include(f):
            if belongs(f,{name}):return True
            if name in ('renpy','pygame') and f==Path('native/kanti_voice.py'):return True
            if str(f).startswith('native/bin/'):
                return name not in ('libgdx','fabric') and 'jni' not in f.name
            return False
        package(name,include)
    else:
        package(name,lambda f:f.parts[0]==name,lambda f:str(f.relative_to(name)))
for platform in targets:build(platform)
package('games',lambda f:True,lambda f:'kanti-tts/'+str(f))
with (dist/'SHA256SUMS').open('w') as out:
    for p in sorted(dist.glob('kanti-tts-*.zip')):
        print(hashlib.sha256(p.read_bytes()).hexdigest(),p.name,sep='  ',file=out)
