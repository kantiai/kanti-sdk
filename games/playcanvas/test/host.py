from playwright.sync_api import sync_playwright
from pathlib import Path
import os
with sync_playwright() as driver:
    browser=driver.chromium.launch(headless=True,args=['--disable-gpu'])
    page=browser.new_page(offline=True)
    page.set_content('<canvas width="320" height="200"></canvas><button>Speak</button>')
    errors=[]
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.add_script_tag(path=os.environ['PLAYCANVAS_JS'])
    page.evaluate("""()=>{
        const canvas=document.querySelector("canvas")
        window.game=new pc.Application(canvas,{graphicsDevice:new pc.NullGraphicsDevice(canvas)})
    }""")
    page.add_script_tag(path='playcanvas/KantiTiny.js')
    page.evaluate("""()=>{
        const npc=new pc.Entity("Guide",game)
        game.root.addChild(npc)
        npc.addComponent('script')
        const actor=npc.script.create('kantiSay')
        window.levels=[]
        npc.on('loudness',v=>levels.push(v))
        game.start()
        window.actor=actor
        document.querySelector("button").onclick=async()=>{
            await actor.speak("Welcome home.")
            window.done=true
        }
    }""")
    assert not errors,errors
    rows=page.evaluate("""async lines=>{
        const rows=[]
        for(const line of lines){
            const pcm=await actor.voice.say(line)
            let h=2166136261
            for(const b of new Uint8Array(pcm.buffer)) h=Math.imul(h^b,16777619)>>>0
            rows.push([rows.length+1,pcm.length,h].join(' '))
        }
        return rows
    }""",Path('test/sentences.txt').read_text().splitlines())
    assert len(rows)==50 and rows==Path('test/expected.txt').read_text().splitlines()
    page.click("button")
    page.wait_for_function("!!window.done",timeout=10000)
    assert page.evaluate("Math.max(...levels)>0 && levels[levels.length-1]===0")
    assert not errors,errors[:2]
    print('PlayCanvas',page.evaluate('pc.version'),'50/50, registered script and loudness')
    browser.close()
