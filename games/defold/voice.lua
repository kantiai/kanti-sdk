local voice=require("kanti")
function voice.play(wav)
    sound.stop("#voice")
    resource.set_sound(go.get("#voice","sound"),wav)
    sound.play("#voice")
end
return voice
