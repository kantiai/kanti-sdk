function scriptRows(source) {
  const text = source.replace(/^\uFEFF/, '').replace(/\r\n?/g, '\n').trim()
  if (!text) throw new TypeError('Enter a character and a line.')
  const rows = []
  if (text.split('\n').filter(x=>x.trim()).every(x=>/^[^,:\n]+:/.test(x))) {
    for (const line of text.split('\n').filter(x=>x.trim())) {
      const pos = line.indexOf(':')
      rows.push([line.slice(0,pos), line.slice(pos+1)])
    }
  } else {
    let quoted = false, field = '', record = [], closed = false
    for (let i=0; i<=text.length; i++) {
      const c = text[i] ?? '\n'
      if (quoted) {
        if (c !== '"') field += c
        else if (text[i+1] === '"') { field += '"'; i++ }
        else { quoted = false; closed = true }
      } else if (c===',' || c==='\n') {
        record.push(field.trim())
        field = ''
        closed = false
        if (c==='\n') {
          if (record.length > 1 || record[0]) rows.push(record)
          record = []
        }
      } else if (c==='"' && !field.trim() && !closed) { quoted = true; field='' }
      else if (closed && c.trim()) throw new SyntaxError('Text after closing quote.')
      else field += c
    }
    if (quoted) throw new SyntaxError('Close the quoted dialogue.')
    if (/^(character|name|speaker)$/i.test(rows[0]?.[0]) && /^text$/i.test(rows[0][1])) rows.shift()
  }
  if (!rows.length) throw new TypeError('No dialogue found.')
  return rows.map((row,i) => {
    const [character, text] = row.map(s=>s.trim())
    if (!character || !text || row.length!==2 || row.join('').includes('\0'))
      throw new TypeError('Line '+(i+1)+' needs a name and text. Quote text containing commas.')
    const name = character.normalize('NFKD').replace(/[^a-zA-Z0-9]+/g,'_').replace(/^_|_$/g,'').slice(0,48)
    return {line:i+1, character, text, key:'kt_'+String(i+1).padStart(4,'0')+'_'+(name || 'npc')}
  })
}

// Match active 20 ms windows at -21 dBFS with a -1 dBFS sample peak ceiling.
function matchLevel(input) {
  const pcm = new Int16Array(input.length)
  let energy=0, count=0
  for (let i=0;i<input.length;i+=480) {
    let sum=0, end=Math.min(i+480,input.length)
    for (let j=i;j<end;j++) sum+=input[j]*input[j]
    if (sum>(end-i)*10737) { energy+=sum; count+=end-i }
  }
  if (!count) throw new RangeError('No audible speech in line.')
  const gain = 32768 * Math.pow(10,-21/20) / Math.sqrt(energy/count)
  for(let i=0;i<pcm.length;i++) {
    const x = input[i]*gain
    const a = Math.abs(x)
    pcm[i] = Math.round(a<=23000 ? x : Math.sign(x)*(23000+6200*Math.tanh((a-23000)/6200)))
  }
  return pcm
}

function splitLine(pcm, limit=24000*295) {
  const parts=[]
  let i=0
  while (i<pcm.length) {
    let end=Math.min(i+limit,pcm.length)
    if (end<pcm.length) {
      let best=Infinity, choice=end
      for(let j=end;j>Math.max(i+480,end-24000*2);j-=240) {
        let power=0
        for(let k=j-240;k<j;k++) power+=pcm[k]*pcm[k]
        if(power<best) {best=power;choice=j}
      }
      end=choice
    }
    parts.push(pcm.subarray(i,end))
    i=end
  }
  return parts
}

function players(lines,templates) {
  const flat=lines.flatMap(x=>x.files)
  const lua=lines.map(x=>'    { '+x.files.map(f=>'"" --[['+f.name+']]').join(', ')+' },').join('\n')
  const files=flat.map((f,i)=>'    # '+i+' '+f.name).join('\n')
  let slot=0
  const verse=lines.map(x=>'            '+x.line+' =>\n'+x.files.map((f,i)=>{
    const j=slot++
    const levels=f.mouth.map(v=>(v/255).toFixed(3)).join(',')
    return '                if (Player'+j+' := Players['+j+']):\n'+
      '                    PlayClip(Player'+j+', array{'+levels+'}, '+f.seconds.toFixed(6)+')'
  }).join('\n')).join('\n')
  return {'KantiLines.luau':templates.lua.replace('%ROWS%',lua),
          'kanti_lines.verse':templates.verse.replace('%FILES%',files).replace('%ROWS%',verse)}
}

async function bake(source, voice, templates, save, progress=()=>{}) {
  const rows=scriptRows(source)
  for(const row of rows) {
    progress(row.line,rows.length)
    const samples=await voice.say(row.text)
    const chunks=splitLine(matchLevel(samples))
    row.files=[]
    for (const [i,pcm] of chunks.entries()) {
      const name=row.key+(chunks.length>1?'_'+String(i+1).padStart(3,'0'):'')+'.wav'
      await save(name,voice.wav(pcm))
      const mouth=[]
      for(let p=0;p<pcm.length;p+=960) {
        let energy=0
        const end=Math.min(p+960,pcm.length)
        for(let k=p;k<end;k++) energy+=pcm[k]*pcm[k]
        mouth.push(Math.min(255,Math.round(1530*Math.sqrt(energy/(end-p))/32768)))
      }
      row.files.push({name, seconds:pcm.length/24000, samples:pcm.length,mouth})
    }
  }
  const extras={...players(rows,templates),'lines.json':JSON.stringify({sampleRate:24000,mouthHz:25,lines:rows},null,2)}
  for(const [name,text] of Object.entries(extras)) await save(name,new TextEncoder().encode(text))
  return rows
}
if(typeof module!=="undefined") module.exports={bake,players,scriptRows,matchLevel,splitLine}
