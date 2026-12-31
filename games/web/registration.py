"""Run each browser host's event glue against its smallest event interface."""
import json,zipfile
from pathlib import Path
from playwright.sync_api import sync_playwright

with sync_playwright() as driver:
    browser=driver.chromium.launch(headless=True,args=['--disable-gpu'])
    for name in ['playcanvas','gamemaker','cocos','rpgmaker','construct','gdevelop']:
        page=browser.new_page(offline=True)
        errors=[]
        page.on('pageerror',lambda err:errors.append(str(err)))
        page.set_content('<button>Speak</button>')
        page.add_script_tag(content="""
        const values=[]
        const level=v=>values.push(v)
        const scene={emit:(type,v)=>{if(type==='loudness')level(v)}}
        globalThis.PluginManager={parameters:()=>({mouth:'1',messages:'false'}),registerCommand:(n,a,fn)=>{if(a==='speak')globalThis.runCommand=fn}}
        globalThis.AudioManager={seVolume:90}
        globalThis.$gameVariables={setValue:(id,v)=>level(v/100)}
        globalThis.pc={createScript:n=>globalThis.Actor=class {
            constructor(){this.entity={fire:scene.emit};this.initialize()}
            on(){}
        }}
        globalThis.C3={Plugins:{}}
        globalThis.ISDKPluginBase=globalThis.ISDKObjectTypeBase=globalThis.ISDKInstanceBase=class {}
        globalThis.gdjs={}
        const runtimeScene={getVariables:()=>({get:n=>({setNumber:level,setString(){}})})}
        const eventsFunctionContext={getArgument:()=> 'Home.'}
        """)
        if name=='construct':
            z=zipfile.ZipFile('construct/kanti-tts.c3addon')
            source=z.read('c3runtime/main.js').decode()
            trigger="""const c=new C3.Plugins.KantiTiny.Instance()
            Object.defineProperty(c,'level',{set:level})
            C3.Plugins.KantiTiny.Acts.Speak.call(c,'Home.')"""
        elif name=='gdevelop':
            fs=json.loads(Path('gdevelop/KantiTiny.json').read_text())['eventsFunctions']
            source=fs[0]['events'][0]['inlineCode']
            trigger=fs[1]['events'][0]['inlineCode']+';setInterval(()=>level(gdjs.__kantiTiny.level),12)'
        else:
            source=Path(name+'/KantiTiny.js').read_text()
            trigger={'playcanvas':"new Actor().speak('Home.')",
                     'gamemaker':"kt_speak('Home.'); setInterval(()=>level(kt_loudness()),12)",
                     'cocos':"Kanti.forNode(scene).speak('Home.')",
                     'rpgmaker':"runCommand({text:'Home.',reading:'0'})"}[name]
        page.add_script_tag(content=source)
        page.add_script_tag(content='document.querySelector("button").onclick=()=>{'+trigger+'}')
        assert not errors,(name,errors)
        page.click('button')
        page.wait_for_function("Math.max(...values)>0 && values[values.length-1]===0",timeout=8000)
        assert not errors,(name,errors)
        print(name,'speak + meter through host callback',flush=True)
        page.close()
    browser.close()
