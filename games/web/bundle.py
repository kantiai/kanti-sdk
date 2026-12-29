"""Inline the kanti-tts browser entry for file:// and classic script hosts."""
from pathlib import Path
import json
root = Path(__file__).resolve().parent / 'npm'
def inline(name):
    return '\n'.join(line.replace('export ', '', 1) if line.startswith('export ') else line
                     for line in (root / name).read_text().splitlines()
                     if not line.startswith(('import ', 'export {KantiError')))
def bundle():
    source = (root / 'voice.js').read_text().strip().removeprefix('export default ')
    return ('globalThis.Kanti = (()=>{\nconst source = ' + source + ';\n' +
            inline('core.js') + '\n' + inline('index.js').replace('new Worker(workerURL, {type: "module"})','new Worker(workerURL)') +
            '\nreturn {say,stream,speak,sampleRate,wav,workerSource,KantiError};})();\n')
if __name__ == '__main__':
    print(bundle())
