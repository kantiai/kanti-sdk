local voice=require("voice")
local mouth=display.newRect(display.contentCenterX,display.contentCenterY,60,4)
local last=system.getTimer()
Runtime:addEventListener("enterFrame",function(event)
    voice.update((event.time-last)/1000)
    last=event.time
end)
voice.speak("The ferry leaves at six.",function(v) mouth.height=4+50*v end)
