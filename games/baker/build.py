"""Builds the offline page, and with a folder as argument the itch.io upload and the page for kantiai.com."""
from pathlib import Path
import json,sys,zipfile
sys.path.insert(0,'web')
from bundle import bundle
p=Path('baker')
page=(p/'page.html').read_text()
templates={'lua':Path('roblox/template.luau').read_text(),'verse':Path('uefn/template.verse').read_text()}
for key,text in [('BUNDLE',bundle()),('CORE',(p/'core.js').read_text()),('ZIP',(p/'zip.js').read_text()),('TEMPLATES',json.dumps(templates))]:
    page=page.replace('/*'+key+'*/',text.replace('</script','<\\/script'))
(p/'kanti-lines.html').write_text(page.replace('<!--HEAD-->\n',''))

if len(sys.argv)>1:
    out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
    def legal(z):
        for name in ['LICENSE','NOTICE','CMUDICT-LICENSE']: z.write(p/name,name)
    with zipfile.ZipFile(out/'voice-line-baker-itch.zip','w',zipfile.ZIP_DEFLATED) as z:
        z.writestr('index.html',page.replace('utm_source=baker','utm_source=itch')); legal(z)
    address='https://kantiai.com/voice-line-baker/'
    head=f'''<link rel="canonical" href="{address}">
<meta property="og:type" content="website"><meta property="og:url" content="{address}">
<meta property="og:title" content="Paste a script. Download the voices.">
<meta property="og:description" content="Turn game dialogue into named WAV files with a mouth track. In your browser, offline.">
<meta property="og:image" content="{address}card.png"><meta name="twitter:card" content="summary_large_image">'''
    site=out/'voice-line-baker'; site.mkdir(exist_ok=True)
    (site/'index.html').write_text(page.replace('<!--HEAD-->',head).replace('https://kantiai.com/?utm_source=baker&amp;utm_medium=tool','/'))
    for name in ['LICENSE','NOTICE','CMUDICT-LICENSE']: (site/(name+'.txt')).write_text((p/name).read_text())
