if(globalThis.PluginManager){
  let activeVoice
  PluginManager.registerCommand('KantiTiny','speak',({text,variable})=>{
    activeVoice?.stop()
    activeVoice=globalThis.Kanti.attach(v=>$gameVariables.setValue(Number(variable),Math.round(100*v)))
    activeVoice.speak(text).catch(console.error)
  })
}
