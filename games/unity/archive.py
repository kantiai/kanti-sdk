"""Package the Assets tree and preserve stable Unity file identities outside the editor."""
import io, hashlib, tarfile
from pathlib import Path
base = Path(__file__).parent
root = base/'Assets/KantiTiny'
def guid(p):
    return hashlib.sha256(p.relative_to(base).as_posix().encode()).hexdigest()[:32]

def meta(p):
    m = p.with_name(p.name+'.meta')
    if not m.exists():
        kind = {'.cs':'MonoImporter','.asmdef':'AssemblyDefinitionImporter'}.get(p.suffix,'DefaultImporter')
        props = 'folderAsset: yes\n' if p.is_dir() else ''
        if p.suffix in ('.c','.h','.inc'):
            kind = 'PluginImporter'
            text = (root/'Runtime/Plugins/WebGL/Kanti.jslib.meta').read_text()
            text = text.replace('WebGL: WebGL','iPhone: iOS').replace('CPU: AnyCPU','CPU: AnyCPU')
            m.write_text(text.replace(text.splitlines()[1], 'guid: '+guid(p)))
        else:
            m.write_text(f'fileFormatVersion: 2\nguid: {guid(p)}\n{props}{kind}:\n  externalObjects: {{}}\n  userData:\n  assetBundleName:\n  assetBundleVariant:\n')
    return m

def anonymous(info):
    info.uid = info.gid = 0
    info.uname = info.gname = ''
    info.mtime = 1798502400
    return info

def archive():
    with tarfile.open(base/'kanti-tts.unitypackage','w:gz',format=tarfile.USTAR_FORMAT) as package:
        for p in [root,*sorted(root.rglob('*'))]:
            if p.suffix == '.meta': continue
            m = meta(p)
            key = next(line.split()[1] for line in m.read_text().splitlines() if line.startswith('guid:'))
            package.add(m,key+'/asset.meta',filter=anonymous)
            if p.is_file(): package.add(p,key+'/asset',filter=anonymous)
            data = p.relative_to(base).as_posix().encode()
            info = tarfile.TarInfo(key+'/pathname')
            info.size = len(data)
            package.addfile(info,io.BytesIO(data))
    with tarfile.open(base/'kanti-tts.unitypackage') as package:
        paths = [package.extractfile(x).read().decode() for x in package if x.name.endswith('pathname')]
        for name in ['LICENSE','NOTICE','CMUDICT-LICENSE','KantiTinyDemo.unity','KantiSay.cs','kanti.bundle']:
            assert any(p.endswith('/'+name) for p in paths),name
        print(len(paths),'Unity assets')
    make_upm()

def make_upm():
    with tarfile.open(base/'com.kantiai.kanti-tts-1.1.0.tgz','w:gz') as upm:
        upm.add(root,'package',filter=anonymous)
if __name__ == '__main__':
    import sys
    make_upm() if '--upm-only' in sys.argv else archive()
