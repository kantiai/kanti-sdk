globalThis.Kanti.forScene=function(scene){
  const voice=globalThis.Kanti.attach(level=>scene.events.emit('loudness',level))
  scene.events.once('shutdown',voice.stop)
  return voice
}
