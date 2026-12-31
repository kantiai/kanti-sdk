(() => {
  if (!globalThis.PluginManager) return
  const parameters = PluginManager.parameters('KantiTiny')
  const everyMessage = parameters.messages !== 'false'
  const speakers = JSON.parse(parameters.speakers || '[]').map(name => name.trim()).filter(Boolean)
  const mouth = Number(parameters.mouth || 0)
  const loud = Number(parameters.volume ?? 90) / 100

  let shown = 0
  const voice = globalThis.Kanti.attach(level => {
    const value = Math.round(level * 100)
    if (mouth && value !== shown && globalThis.$gameVariables) $gameVariables.setValue(mouth, value)
    shown = value
  })

  // What a person would read out: no colours, icons or waits.
  function spoken(text) {
    return text.replace(/\x1b(?:[A-Z]+(?:\[[^\]]*\]|<[^>]*>)?|[^A-Z])/gi, '').replace(/\s+/g, ' ').trim()
  }
  function speak(text, reading) {
    voice.volume = loud * AudioManager.seVolume / 100
    voice.speak(text, reading > 0 ? reading : undefined).catch(error => console.error('Kanti Tiny:', error.message))
  }

  if (everyMessage) {
    const start = Window_Message.prototype.startMessage
    Window_Message.prototype.startMessage = function() {
      start.apply(this, arguments)
      const name = spoken(this.convertEscapeCharacters($gameMessage.speakerName?.() || ''))
      const text = spoken(this.convertEscapeCharacters($gameMessage.allText()))
      voice.stop()
      if (/[a-z0-9]/i.test(text) && (!speakers.length || speakers.includes(name))) speak(text)
    }
    const end = Window_Message.prototype.terminateMessage
    Window_Message.prototype.terminateMessage = function() {
      voice.stop()
      end.apply(this, arguments)
    }
  }
  PluginManager.registerCommand?.('KantiTiny', 'speak', ({text, reading}) => speak(text, Number(reading)))
  PluginManager.registerCommand?.('KantiTiny', 'stop', () => voice.stop())
})()
