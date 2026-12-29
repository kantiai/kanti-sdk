import pathlib,zipfile,os
from playwright.sync_api import sync_playwright
root=pathlib.Path.cwd()
with sync_playwright() as p:
    browser=p.chromium.launch(headless=True,args=['--disable-gpu'])
    page=browser.new_page(offline=True)
    errors=[]
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.on("console",lambda x: print(x.type,x.text[:140]))
    page.goto((root/'baker/kanti-lines.html').as_uri())
    page.set_input_files('#pick','baker/example/script.csv')
    page.wait_for_function("document.querySelector('textarea').value.startsWith('character')")
    page.click('#make')
    page.wait_for_function("!document.querySelector('#make').disabled",timeout=30000)
    print(page.inner_text('#status'), errors)
    assert page.is_visible('#save')
    assert not errors, errors
    page.evaluate("document.querySelector('audio').play()")
    page.wait_for_function("Number(document.querySelector('#mouth').getAttribute('height'))>3.1",timeout=4000)
    page.wait_for_function("document.querySelector('audio').ended && document.querySelector('#mouth').getAttribute('height')==='3'",timeout=5000)
    print('Live mouth preview and reset passed')
    with page.expect_download() as d: page.click('#save')
    with zipfile.ZipFile(d.value.path()) as z:
        assert z.testzip() is None
        assert len(z.namelist())==6
        for f in z.namelist(): assert z.read(f)==(root/'baker/build'/f).read_bytes(), f
    page.evaluate("""()=>{
        const dataTransfer=new DataTransfer()
        dataTransfer.items.add(new File(['Mira: Welcome.'],'guide.txt',{type:'text/plain'}))
        document.dispatchEvent(new DragEvent('drop',{dataTransfer}))
    }""")
    page.wait_for_function("document.querySelector('textarea').value==='Mira: Welcome.'")
    page.click('#make')
    page.wait_for_function("document.querySelector('#status').textContent==='1 clip ready.'",timeout=12000)
    page.set_viewport_size({'width':390,'height':844})
    assert page.evaluate('document.documentElement.scrollWidth<=innerWidth')
    page.fill('#dialogue','  ')
    page.click('#make')
    page.wait_for_function("document.querySelector('#status').textContent.includes('Enter')")
    browser.close()
    print('Offline HTML passed, ZIP identical to CLI, blank rejected')
