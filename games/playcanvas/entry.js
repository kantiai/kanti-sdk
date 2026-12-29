if(globalThis.pc){
  const Character=pc.createScript('kantiSay')
  Character.prototype.initialize=function(){
    this.voice=globalThis.Kanti.attach(v=>this.entity.fire('loudness',v))
    this.on('destroy',this.voice.stop)
  }
  Character.prototype.speak=function(text,seed){return this.voice.speak(text,seed)}
}
