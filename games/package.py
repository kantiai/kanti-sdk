"""Assemble a local SDK and engine downloads from the committed file inventory."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo
import hashlib,subprocess,shutil,sys,tempfile
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root/'stores'))
from repos import REPOS,make
dist=root/'dist'
dist.mkdir(exist_ok=True)
files=[Path(f) for f in subprocess.check_output(['git','ls-files','-z'],cwd=root).decode().split('\0') if f and f not in {'character.css','character.js'}]
legal={Path(n) for n in ['NOTICE','CMUDICT-LICENSE','LICENSE']}
targets=[*REPOS,'godot','unity','defold','phaser','playcanvas']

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
            if name!='games' and 'test' in f.parts:continue
            add(archive,f,rename(f))
    with ZipFile(out) as archive:
        assert archive.testzip() is None
        paths=archive.namelist()
        assert len(set(paths))==len(paths)
        for item in legal:
            assert any(Path(s).name==item.name for s in paths),(name,item)
    print(name,out.stat().st_size)

def repository(name):
    """The same files as the toolkit's own repository, see stores/repos.py."""
    out=dist/f'kanti-tts-{name}.zip'
    with tempfile.TemporaryDirectory(dir=dist) as folder:
        repo=make(name,Path(folder))
        with ZipFile(out,'w') as archive:
            for f in sorted(repo.rglob('*')):
                if f.is_file():add(archive,f,str(f.relative_to(repo)))
    print(name,out.stat().st_size)

def build(name):
    if name in ['unreal','defold']:
        out=dist/f'kanti-tts-{name}.zip'
        shutil.copyfile(Path(name)/'kanti-tts.zip',out)
        with ZipFile(out) as archive:
            assert archive.testzip() is None
            for item in legal:
                assert any(Path(s).name==item.name for s in archive.namelist())
        print(name,out.stat().st_size)
    elif name in REPOS:
        repository(name)
    elif name=='godot':
        package(name,lambda f: f.parts[0]=='godot' and f.parts[1] not in {'test','src','build.sh','LISTING.md','.gitattributes'},lambda f:str(f.relative_to('godot')))
    elif name=='unity':
        package(name,lambda f:f in legal or (f.parts[0]=='unity' and
            (f.suffix in ['.unitypackage','.tgz'] or f==Path('unity/README.md'))),lambda f:f.name)
    else:
        package(name,lambda f:f.parts[0]==name,lambda f:str(f.relative_to(name)))
for platform in targets:build(platform)
package('games',lambda f:True,lambda f:'kanti-tts/'+str(f))
with (dist/'SHA256SUMS').open('w') as out:
    for p in sorted(dist.glob('kanti-tts-*.zip')):
        print(hashlib.sha256(p.read_bytes()).hexdigest(),p.name,sep='  ',file=out)
