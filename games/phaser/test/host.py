from playwright.sync_api import sync_playwright
from pathlib import Path
import os
with sync_playwright() as driver:
    browser = driver.chromium.launch(headless=True,args=['--disable-gpu'])
    page = browser.new_page(offline=True)
    errors=[]
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.set_content('<main id="game"></main><button>Speak</button>')
    page.add_script_tag(path=os.environ['PHASER_JS'])
    page.add_script_tag(path='phaser/KantiTiny.js')
    page.add_script_tag(content="""
        const game=new Phaser.Game({
            type:Phaser.CANVAS,parent:'game',width:320,height:240,
            audio:{noAudio:true},banner:false,
            scene:{create(){
                const mouth=this.add.ellipse(160,130,46,5,0xffbb66)
                window.actor=Kanti.forScene(this)
                window.peak=0
                this.events.on('loudness',v=>{
                    mouth.scaleY=1+v*6
                    window.peak=Math.max(window.peak,v)
                    window.last=v
                })
                document.querySelector('button').onclick=async()=>{
                    await window.actor.speak('Hello!')
                    window.ended=true
                }
            }}
        })
    """)
    page.wait_for_function('!!window.actor',timeout=12000)
    lines=Path('test/sentences.txt').read_text().splitlines()
    results=page.evaluate("""async lines=>{
        const results=[]
        for (const line of lines){
            const pcm=await actor.say(line)
            let sum=2166136261
            for(const b of new Uint8Array(pcm.buffer))sum=Math.imul(sum^b,16777619)>>>0
            results.push([results.length+1,pcm.length,sum].join(' '))
        }
        return results
    }""",lines)
    assert len(results)==50 and results==Path('test/expected.txt').read_text().splitlines()
    page.click('button')
    page.wait_for_function('!!window.ended',timeout=10000)
    print(page.evaluate('[Phaser.VERSION,window.peak,window.last]'))
    assert page.evaluate('window.peak>0 && window.last===0')
    assert not errors,errors
    browser.close()
    print('Phaser scene 50/50 + meter')
