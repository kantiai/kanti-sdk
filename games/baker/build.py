from pathlib import Path
import json,sys
sys.path.insert(0,'web')
from bundle import bundle
p=Path('baker')
page=(p/'page.html').read_text()
templates={'lua':Path('roblox/template.luau').read_text(),'verse':Path('uefn/template.verse').read_text()}
for key,text in [('BUNDLE',bundle()),('CORE',(p/'core.js').read_text()),('ZIP',(p/'zip.js').read_text()),('TEMPLATES',json.dumps(templates))]:
    page=page.replace('/*'+key+'*/',text.replace('</script','<\\/script'))
(p/'kanti-lines.html').write_text(page)
