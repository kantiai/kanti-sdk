import json,subprocess,shutil,sys
from pathlib import Path
root=Path(__file__).resolve().parent
out=root/'addon'
audio=out/'sound/kanti'
scripts=out/'lua/autorun/client'
audio.mkdir(parents=True,exist_ok=True)
scripts.mkdir(parents=True,exist_ok=True)
source=Path(sys.argv[1])
for old in audio.glob('kt_*.wav'): old.unlink()
rows=[]
for row in json.loads((source/'lines.json').read_text())['lines']:
    clips=[]
    for f in row['files']:
        name=Path(f['name']).name
        wav=name.lower()
        subprocess.run(['ffmpeg','-v','error','-threads','1','-y','-i',str(source/name),'-ac','1','-ar','44100','-c:a','pcm_s16le',str(audio/wav)],check=True)
        clips.append(json.dumps('sound/kanti/'+wav))
    rows.append('{'+','.join(clips)+'}')
(scripts/'kanti.lua').write_text((root/'template.lua').read_text().replace('--CLIPS',',\n'.join(rows)))
for f in ['LICENSE','NOTICE','CMUDICT-LICENSE']:shutil.copyfile(root/f,out/f)
