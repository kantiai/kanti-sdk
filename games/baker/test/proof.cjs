const assert=require('node:assert/strict')
const fs=require('node:fs')
const {scriptRows,splitLine,matchLevel}=require('../core.js')
async function main(){
 const voice=await import('../../web/npm/node.js')
 const lines=fs.readFileSync('test/sentences.txt','utf8').trim().split('\n')
 const expected=fs.readFileSync('test/expected.txt','utf8').trim().split('\n')
 const rows=scriptRows('character,text\n'+lines.map(x=>'A,"'+x.replaceAll('"','""')+'"').join('\n'))
 assert.equal(rows.length,50)
 for(const row of rows) {
    const pcm=await voice.say(row.text)
    let h=2166136261
    for(const b of voice.wav(pcm).slice(44)) h=Math.imul(h^b,16777619)>>>0
    assert.equal([row.line,pcm.length,h].join(' '),expected[row.line-1])
    assert.ok(matchLevel(pcm).every(x=>Math.abs(x)<=29200))
 }
 assert.equal(scriptRows('Mira: Hello, captain.')[0].text,'Hello, captain.')
 assert.throws(()=>scriptRows('A, '),TypeError)
 assert.throws(()=>scriptRows('A,"bad'),SyntaxError)
 const long=new Int16Array(32000)
 assert.equal(splitLine(long,5000).reduce((a,v)=>a+v.length,0),32000)
 console.log("Baker input 50/50, CSV, levels, split passed")
}
main().catch(e=>{console.error(e);process.exitCode=1})
