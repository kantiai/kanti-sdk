// Stored ZIP32 records. PCM files need no codec in the browser.
function archive(files) {
  const data=[], index=[]
  let offset=0, size=0
  const table=Uint32Array.from({length:256},(_,x)=>{
    for(let j=0;j<8;j++) x=(x>>>1)^((x&1)?0xedb88320:0)
    return x
  })
  function record(n) {
    const bytes=new Uint8Array(n), view=new DataView(bytes.buffer)
    return {bytes,word:(i,x)=>view.setUint16(i,x,true),dword:(i,x)=>view.setUint32(i,x,true)}
  }
  if(files.length>65535) throw new RangeError('Use the CLI for this many clips.')
  for(const [name,bytes] of files) {
    const label=new TextEncoder().encode(name)
    let crc=0xffffffff
    for(const value of bytes) crc=(crc>>>8)^table[(crc^value)&255]
    const local=record(30), central=record(46)
    local.dword(0,0x04034b50); central.dword(0,0x02014b50); central.word(4,20)
    for (const [h,d] of [[local,0],[central,2]]) {
      h.word(4+d,20); h.word(12+d,33); h.dword(14+d,~crc)
      h.dword(18+d,bytes.length); h.dword(22+d,bytes.length); h.word(26+d,label.length)
    }
    central.dword(42,offset)
    data.push(local.bytes,label,bytes); index.push(central.bytes,label)
    offset+=30+label.length+bytes.length
    size+=46+label.length
  }
  if(offset+size>0xffffffff) throw new RangeError('Use the CLI for more than 4 GB.')
  const end=record(22)
  end.dword(0,0x06054b50); end.word(8,files.length); end.word(10,files.length)
  end.dword(12,size); end.dword(16,offset)
  return new Blob([...data,...index,end.bytes],{type:'application/zip'})
}
