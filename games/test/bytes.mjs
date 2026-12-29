import {readFileSync} from 'node:fs'
import {say,stream} from '../web/npm/node.js'
const lines=readFileSync('test/sentences.txt','utf8').trim().split('\n')
const raw=readFileSync('test/build/reference.pcm')
let offset=0
for (const line of lines) {
  const data=await say(line)
  const b=Buffer.from(data.buffer,data.byteOffset,data.byteLength)
  const blocks=[]
  await stream(line,block=>blocks.push(Buffer.from(block.buffer,block.byteOffset,block.byteLength)))
  if(!b.equals(raw.subarray(offset,offset+b.length))||!b.equals(Buffer.concat(blocks)))
    throw Error('PCM mismatch at '+offset)
  offset+=b.length
}
if(offset!==raw.length||lines.length!==50)throw Error('Incomplete comparison')
console.log('Web worker say and stream 50/50, '+offset/2+' samples each')
