function create(){
  const mouth=this.add.ellipse(200,180,60,5,0x122233)
  const voice=Kanti.forScene(this)
  this.events.on('loudness',v=>mouth.scaleY=1+8*v)
  this.input.on('pointerdown',()=>voice.speak('The light is out.'))
}
