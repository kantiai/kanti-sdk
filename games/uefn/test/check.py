from pathlib import Path
import json
p=Path('baker/build')
s=(p/'kanti_lines.verse').read_text()
for row in json.loads((p/'lines.json').read_text())['lines']:
    n=row['line']
    assert f'{n} =>' in s and f'Players[{n-1}]' in s
    assert row['files'][0]['name'] in s
assert '%ROWS%' not in s
print('Verse mappings for 3 lines passed')
assert 'Loudness.Signal(Level)' in s
assert s.count('PlayClip(Player')==4
for r in json.loads((p/'lines.json').read_text())['lines']:
    for f in r['files']:
        assert len(f['mouth'])==(f['samples']+959)//960
