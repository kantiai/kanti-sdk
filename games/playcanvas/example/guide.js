const Guide=pc.createScript('guide')
Guide.prototype.initialize=function(){
  const mouth=this.entity.findByName('Mouth')
  this.entity.on('loudness',v=>mouth.setLocalScale(1,0.1+v,1))
  this.app.mouse.on('mousedown',()=>this.entity.script.kantiSay.speak('Welcome home.'))
}
