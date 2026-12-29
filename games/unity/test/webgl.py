import pathlib
from playwright.sync_api import sync_playwright
p=pathlib.Path
source=p('unity/Assets/KantiTiny/Runtime/Plugins/WebGL/Kanti.jslib').read_text()
sentences=p('test/sentences.txt').read_text().splitlines()
expected=p('test/expected.txt').read_text().splitlines()
with sync_playwright() as driver:
    browser=driver.chromium.launch(headless=True,args=['--disable-gpu'])
    page=browser.new_page(offline=True)
    errors=[]
    page.on('pageerror',lambda exc:errors.append(str(exc)))
    page.on('console',lambda msg:print(msg.type,msg.text[:150]))
    page.add_script_tag(content="""
        const Module={}, LibraryManager={library:{}};
        const mergeInto=Object.assign;
        const HEAP16=new Int16Array(5000);
        const UTF8ToString=ptr=>ptr;
    """+source)
    assert not errors,errors
    actual=page.evaluate("""async lines=>{
        const {KantiStart,KantiRead,KantiClose}=LibraryManager.library
        const results=[]
        for(const line of lines){
            const id=KantiStart(line,0x5eed1234)
            let count=0,h=2166136261
            const end=performance.now()+30000
            for(;;){
                if(performance.now()>end)throw Error('WebGL timeout')
                const n=KantiRead(id,16)
                if(n===-1)break
                if(n===-2)throw Error('WebGL worker failed')
                if(!n){await new Promise(r=>setTimeout(r,5));continue}
                for(const b of new Uint8Array(HEAP16.buffer,16,2*n)) h=Math.imul(h^b,16777619)>>>0
                count+=n
            }
            KantiClose(id)
            results.push([results.length+1,count,h].join(' '))
        }
        return results
    }""",sentences)
    assert len(actual)==50 and actual==expected
    print('WebGL KantiStart/Read/Close 50/50 in Chromium with mock IL2CPP heap')
    browser.close()
