local voice=require("voice")
local mouth=0
function love.load()
    voice.speak("Welcome back, captain.",function(v) mouth=v end)
end
function love.update(dt) voice.update(dt) end
function love.draw()
    love.graphics.setColor(1,.7,.3)
    love.graphics.circle("fill",300,240,110)
    love.graphics.setColor(.1,.1,.2)
    for _,x in ipairs({262,338}) do love.graphics.circle("fill",x,210,9) end
    love.graphics.rectangle("fill",267,260,66,5+mouth*52)
end
