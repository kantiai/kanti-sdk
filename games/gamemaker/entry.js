var kt_voice, kt_level = 0, kt_error = '', kt_turn = 0, kt_busy = false
function kt_open() {
  return kt_voice ??= globalThis.Kanti.attach(level => { kt_level = level })
}
function kt_speak(text) {
  const turn = ++kt_turn
  kt_error = ''
  kt_busy = true
  kt_open().speak(String(text))
    .catch(error => { if (turn === kt_turn) kt_error = error.message })
    .then(() => { if (turn === kt_turn) kt_busy = false })
  return 1
}
function kt_loudness() { return kt_level }
function kt_speaking() { return kt_busy ? 1 : 0 }
function kt_volume(volume) { kt_open().volume = volume; return 1 }
function kt_last_error() { return kt_error }
function kt_stop() {
  kt_turn++
  kt_busy = false
  kt_open().stop()
  return 1
}
