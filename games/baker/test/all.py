import csv,json,math,struct,subprocess,wave
from pathlib import Path
base=Path('baker/build/all')
base.mkdir(parents=True,exist_ok=True)
rows=Path('test/sentences.txt').read_text().splitlines()
with (base/'script.csv').open('w') as f:
    out=csv.writer(f)
    out.writerow(['character','text'])
    for i,text in enumerate(rows):out.writerow([['Mira','Theo'][i%2],text])
subprocess.run(['node','baker/kanti-lines',str(base/'script.csv'),str(base)],check=True)
manifest=json.loads((base/'lines.json').read_text())
refs=Path('test/expected.txt').read_text().splitlines()
verse=(base/'kanti_lines.verse').read_text()
assert len(manifest['lines'])==len(rows)==len(refs)==50
levels=[]
for i,row in enumerate(manifest['lines']):
    assert row['text']==rows[i]
    assert row['line']==i+1
    entry,=row['files']
    assert f'Players[{i}]' in verse and entry['name'] in verse
    with wave.open(str(base/entry['name']),'rb') as w:
        size=w.getnframes()
        assert size==entry['samples']==int(refs[i].split()[1])
        assert w.getframerate()==24000 and w.getsampwidth()==2 and w.getnchannels()==1
        pcm=memoryview(w.readframes(size)).cast('h')
        assert max(map(abs,pcm))<=29200
        assert len(entry['mouth'])==math.ceil(size/960)
        energy=count=0
        for j in range(0,len(pcm),480):
            block=pcm[j:j+480]
            x=sum(v*v for v in block)
            if x>10737*len(block):
                energy+=x
                count+=len(block)
        levels.append(10*math.log10(energy/count/32768**2))
print('WAV and Verse 50/50. Active RMS range',round(min(levels),2),round(max(levels),2),'dBFS')
assert all(-22.5<v<-19.5 for v in levels)
subprocess.run(['python3','roblox/test/player.py',str(base)],check=True)
