import importlib,sys
from pathlib import Path
v=importlib.import_module('kanti_'+sys.argv[1])
lines=Path('test/sentences.txt').read_text().splitlines()
rows=Path('test/expected.txt').read_text().splitlines()
assert len(lines)==len(rows)==50
for i,text in enumerate(lines):
    raw=v.say(text).result()
    h=2166136261
    for b in raw: h=((h^b)*16777619)&0xffffffff
    assert rows[i]==f'{i+1} {len(raw)//2} {h}'
    if i==0:
        blocks=[]
        v.stream(text,blocks.append).result()
        assert b''.join(blocks)==raw
try: v.say(' ')
except v.TextError: pass
else: raise AssertionError('empty accepted')
waves=[]
actor=v.KantiSay() if sys.argv[1]=='pygame' else v.KantiSay(waves.append)
actor._play=waves.append
actor.speak('Welcome home.').result()
actor.update()
assert waves[0][:4]==b'RIFF'
print(v.__name__,'50/50 + stream, empty, WAV')
