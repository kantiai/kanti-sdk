function love.conf(t)
    t.identity = "kanti-test"
    t.window = false
    for _, name in ipairs({"graphics", "window", "joystick", "keyboard", "mouse", "touch", "video", "physics"}) do
        t.modules[name] = false
    end
end
