var kt_voice, kt_level=0, kt_error=''
function kt_speak(text){
  kt_voice ??= globalThis.Kanti.attach(v=>kt_level=v)
  kt_error=''
  kt_voice.speak(text).catch(e=>{kt_error=e.code || e.message})
}
function kt_loudness(){return kt_level}
function kt_last_error(){return kt_error}
function kt_stop(){kt_voice?.stop()}
