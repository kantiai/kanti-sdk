local mouth=0
concommand.Add("kanti_guide",function()
    KantiPlayLine(1,function(v) mouth=v end)
end)
hook.Add("HUDPaint","GuideMouth",function()
    surface.SetDrawColor(255,170,60)
    surface.DrawRect(130,130,60,5+40*mouth)
end)
