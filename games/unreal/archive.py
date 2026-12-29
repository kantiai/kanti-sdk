from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED

root=Path('unreal/Kanti')
with ZipFile('unreal/kanti-tts.zip','w',ZIP_DEFLATED) as archive:
    archive.writestr('Kanti/Content/',b'')
    for p in sorted(root.rglob('*')):
        if p.is_file() and p.name!='.DS_Store' and not set(p.parts)&{'Binaries','Intermediate','Saved'}:
            archive.write(p,p.relative_to('unreal'))
    dest='Kanti/Source/ThirdParty/KantiSource/'
    for p in sorted(Path('engine').iterdir()):
        if p.suffix in ('.h','.inc') or p.name in ['kt.c','g2p.c']:
            archive.write(p,dest+str(p))
    archive.write('native/voice.c',dest+'native/voice.c')
    archive.write("native/bare/string.h",dest+"native/bare/string.h")
    archive.write('unreal/native.sh',dest+'native.sh')
