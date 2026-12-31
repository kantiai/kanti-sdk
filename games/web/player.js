;(function(voice){
  let context
  function attach(loudness=()=>{}) {
    let current, gain, volume=1, generation=0
    function stop(){
      generation++
      if(current) { current.stop(); current=null }
      loudness(0)
    }
    async function speak(text,seed=0x5eed1234){
      if(typeof text!=='string' || !text.trim()) throw new voice.KantiError('TEXT','Enter English text.')
      stop()
      const ticket=generation
      if(!context) context=new AudioContext()
      if(context.state!=='running') await context.resume()
      const pcm=await voice.say(text,seed)
      if(ticket!==generation)return
      const buffer=context.createBuffer(1,pcm.length,voice.sampleRate)
      const samples=buffer.getChannelData(0)
      for(let i=0;i<pcm.length;i++){
        samples[i]=pcm[i]/32768
        if((i&131071)===131071)await new Promise(requestAnimationFrame)
      }
      if(ticket!==generation)return
      const node=context.createBufferSource()
      current=node
      node.buffer=buffer
      gain=context.createGain()
      gain.gain.value=volume
      node.connect(gain).connect(context.destination)
      return new Promise(resolve=>{
        let frame
        const start=context.currentTime
        function tick(){
          if(current!==node)return
          const i=Math.floor((context.currentTime-start)*voice.sampleRate)
          let sum=0
          for(let j=i;j<Math.min(i+480,samples.length);j++)sum+=samples[j]**2
          loudness(Math.min(1,6*Math.sqrt(sum/480)))
          frame=requestAnimationFrame(tick)
        }
        node.onended=()=>{
          cancelAnimationFrame(frame)
          node.disconnect()
          if(current===node){current=null;loudness(0)}
          resolve()
        }
        node.start()
        tick()
      })
    }
    return {say:voice.say,stream:voice.stream,speak,stop,sampleRate:voice.sampleRate,
      get volume(){return volume},
      set volume(value){
        volume=Math.min(1,Math.max(0,value))
        if(gain)gain.gain.value=volume
      }}
  }
  voice.attach=attach
})(globalThis.Kanti);
