local native = kanti_native or require("kanti_native")
local voice = {sampleRate=24000}
local tasks={}
local playing=nil

function voice.say(text,done,seed)
    local job=native.start(text,seed,false)
    tasks[job]={done=done}
    return job
end
function voice.stream(text,onSamples,seed,done)
    local job=native.start(text,seed,true)
    tasks[job]={onSamples=onSamples,done=done}
    return job
end
function voice.speak(text,loudness,seed)
    local path=voice.path and voice.path()
    local job=native.start(text,seed,false,path)
    tasks[job]={done=function(wav,levels)
        if playing and playing.meter then playing.meter(0) end
        voice.play(wav,path)
        playing={levels=levels,time=0,meter=loudness}
    end}
    return job
end
function voice.update(dt)
    for job,task in pairs(tasks) do
        for _=1,32 do
            local kind,data,levels=native.poll(job)
            if not kind then break end
            if kind=="done" then
                tasks[job]=nil
                if task.done then task.done(data,levels) end
                break
            end
            task.onSamples(data)
        end
    end
    if playing then
        local value=playing.levels:byte(math.floor(playing.time*125)+1)
        if playing.meter then playing.meter((value or 0)/255) end
        playing.time=playing.time+dt
        if not value then playing=nil end
    end
end
return voice
