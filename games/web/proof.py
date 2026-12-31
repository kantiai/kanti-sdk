from pathlib import Path
from playwright.sync_api import sync_playwright
import sys,zipfile,json
lines=Path('test/sentences.txt').read_text().splitlines()
expected=Path('test/expected.txt').read_text().splitlines()
assert len(lines)==len(expected)==50
with sync_playwright() as p:
    browser=p.chromium.launch(headless=True,args=['--disable-gpu'])
    for name in sys.argv[1:]:
        page=browser.new_page(offline=True)
        errors=[]
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.set_content('<button>Speak</button>')
        code=''
        if name=='construct':
            z=zipfile.ZipFile('construct/kanti-tts.c3addon')
            for f in json.loads(z.read('addon.json'))['file-list']: assert f in z.namelist()
            code='globalThis.C3={Plugins:{}}; globalThis.ISDKPluginBase=globalThis.ISDKObjectTypeBase=globalThis.ISDKInstanceBase=class {};\n'+z.read('c3runtime/main.js').decode()
        elif name=='gdevelop':
            data=json.loads(Path('gdevelop/KantiTiny.json').read_text())
            code='globalThis.gdjs={};'+data['eventsFunctions'][0]['events'][0]['inlineCode']
        else: code=Path(name+'/KantiTiny.js').read_text()
        page.add_script_tag(content=code)
        assert not errors,errors
        r=page.evaluate('''async ([lines,name])=>{
          const voice=name==='phaser'?Kanti.forScene({events:{once(){},emit(){}}}):
              name==='cocos'?Kanti.forNode({emit(){}}):Kanti.attach()
          const result=[]
          for(const line of lines){
            const samples=await voice.say(line)
            let h=2166136261
            for(const b of new Uint8Array(samples.buffer))h=Math.imul(h^b,16777619)>>>0
            result.push([result.length+1,samples.length,h].join(' '))
          }
          let a=0
          await voice.stream(lines[0],x=>a+=x.length)
          if(a!==74112)throw Error('stream length')
          return result
        }''',[lines,name])
        assert r==expected,name
        print(name, '50/50 + stream',flush=True)
        page.evaluate("""()=>{globalThis.levels=[]; document.querySelector('button').onclick=async()=>{
          await Kanti.attach(v=>levels.push(v)).speak('Hello.')
          document.title='ended'
        }}""")
        page.click('button')
        page.wait_for_function("document.title==='ended'",timeout=12000)
        assert page.evaluate("Math.max(...levels)>0 && levels[levels.length-1]===0")
        assert not errors, errors
        page.close()
    browser.close()
