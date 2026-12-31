-- A captain who talks. Press a key or click for the next line.
local kanti = require("kanti")
local captain = kanti.newVoice()
local lines = {
    "Welcome aboard. The ferry leaves at six.",
    "The lighthouse is straight ahead.",
    "Mind the third step, it is loose.",
}
local current = 0

local function nextLine()
    current = current % #lines + 1
    captain:speak(lines[current])
end

function love.load()
    love.window.setMode(960, 600)
    love.window.setTitle("Kanti Tiny")
    love.graphics.setBackgroundColor(love.math.colorFromBytes(23, 42, 58))
    love.graphics.setNewFont(30)
    nextLine()
end

function love.update() kanti.update() end
love.keypressed, love.mousepressed = nextLine, nextLine

function love.draw()
    local g, color = love.graphics, love.math.colorFromBytes
    g.setColor(color(255, 189, 102))
    g.circle("fill", 480, 280, 150)
    g.setColor(color(36, 33, 54))
    g.circle("fill", 428, 252, 13)
    g.circle("fill", 532, 252, 13)
    local mouth = 6 + 60 * captain.loudness
    g.rectangle("fill", 440, 335 - mouth / 2, 80, mouth)
    g.setColor(color(245, 239, 226))
    g.rectangle("fill", 375, 115, 210, 60)
    g.printf(lines[current], 0, 490, 960, "center")
    g.setColor(color(36, 33, 54))
    g.rectangle("fill", 350, 171, 260, 18)
end
