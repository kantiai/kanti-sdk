"""Build a local or URL-installable Defold library from the shared engine."""
from pathlib import Path
import zipfile

with zipfile.ZipFile('defold/kanti-tts.zip','w',zipfile.ZIP_DEFLATED) as z:
    root='kanti-tts/'
    lib=root+'kanti/'
    for item in ['game.project','LICENSE','NOTICE','CMUDICT-LICENSE','README.md']:
        z.write('defold/'+item,root+item)
    for item in ['ext.manifest','LICENSE','NOTICE','CMUDICT-LICENSE']:
        z.write('defold/'+item,lib+item)
    # Defold scans literal require calls, including fallback branches.
    lua=Path('native/kanti.lua').read_text().replace(' or require("kanti_native")','')
    z.writestr(lib+'kanti.lua',lua)
    z.writestr(lib+'voice.lua',Path('defold/voice.lua').read_text().replace('require("kanti")','require("kanti.kanti")'))
    z.write('defold/example/guide.script',root+'example/guide.script')
    z.writestr(lib+'src/kanti.cpp',b'#define KANTI_DEFOLD\n'+Path('native/lua.cpp').read_bytes())
    for f in Path('engine').iterdir():
        if f.suffix in ['.h','.inc']:z.write(f,lib+'src/'+f.name)
    # Defold compiles .c files as C++. These edits change types and linkage only, never the sound.
    cplusplus = {
        'engine/kt.c': [('const kt_job *q = arg;', 'const kt_job *q = (const kt_job *)arg;')],
        'engine/g2p.c': [('G2P_LATIN1[64]', 'G2P_LATIN1[65]')],
        'native/voice.c': [('API void voice_init(void)', '#ifdef __cplusplus\nextern "C" {\n#endif\nAPI void voice_init(void)')],
    }
    times = {'const kt_job *q = arg;': 2} # once for the fast engine, once for the portable one
    for f, edits in cplusplus.items():
        text = Path(f).read_text()
        for before, after in edits:
            want = times.get(before, 1)
            if text.count(before) != want:
                raise SystemExit(f'{f}: expected {want} of "{before}"')
            text = text.replace(before, after)
        if f == 'native/voice.c':
            text += '#ifdef __cplusplus\n}\n#endif\n'
        z.writestr(lib+'src/'+Path(f).name, '#define KT_WEIGHTS "kt_weights.h"\n'+text)
