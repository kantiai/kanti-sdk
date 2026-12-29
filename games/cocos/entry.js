globalThis.Kanti.forNode=function(node){
  return globalThis.Kanti.attach(level=>node.emit('loudness',level))
}
