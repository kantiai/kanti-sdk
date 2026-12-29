package.cpath=os.getenv("KANTI_LIB").."/?.so;"..package.cpath
local bit=require("bit")
local voice=require("voice")
local sentences,expected,number,peak,initial= nil,nil,0,0,0
local queue=false
local spoke=false

function love.errorhandler(error)
    io.stderr:write(debug.traceback(error).."\n")
    return function() return 1 end
end

local function nextLine()
    local text=sentences:read("*l")
    if not text then
        assert(number==50)
        voice.speak("Home.",function(level)
            peak=math.max(level,peak)
            if peak>0 and level==0 then spoke=true end
        end)
        return
    end
    voice.say(text,function(wav)
        number=number+1
        local hash=2166136261
        for i=45,#wav do
            local x=bit.bxor(hash,wav:byte(i))
            hash=bit.tobit(bit.lshift(x,24)+x*403)
        end
        if hash<0 then hash=hash+4294967296 end
        local row=string.format("%d %d %.0f",number,(#wav-44)/2,hash)
        assert(expected:read("*l")==row,row)
        queue=true
    end)
end
function love.load()
    initial=love.timer.getTime()
    sentences=assert(io.open(os.getenv("KANTI_TEST").."/sentences.txt","r"))
    expected=assert(io.open(os.getenv("KANTI_TEST").."/expected.txt","r"))
    nextLine()
end
function love.update(dt)
    if queue then queue=false; nextLine() end
    voice.update(dt)
    if spoke and love.audio.getActiveSourceCount()==0 then
        print("LÖVE 50/50, dummy output and mouth peak",peak)
        love.event.quit(0)
    end
    assert(love.timer.getTime()-initial<120,"timeout")
    love.timer.sleep(0.003)
end
