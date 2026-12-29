using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }

kanti_lines := class(creative_device):
    # Assign one Audio Player per WAV in this order.
%FILES%
    @editable
    Players : []audio_player_device = array{}
    @editable
    FirstLine : int = 1

    Loudness<public> : event(float) = event(float){}

    PlayClip(Player:audio_player_device, Levels:[]float, Seconds:float)<suspends>:void =
        Player.Enable()
        Player.Play()
        Start := GetSimulationElapsedTime()
        var Next : float = 0.0
        for (Level : Levels):
            Loudness.Signal(Level)
            set Next += 0.04
            if (Next < Seconds):
                Sleep(Start + Next - GetSimulationElapsedTime())
        Sleep(Start + Seconds - GetSimulationElapsedTime())
        Loudness.Signal(0.0)

    OnBegin<override>()<suspends>:void =
        PlayLine(FirstLine)

    PlayLine<public>(N:int)<suspends>:void =
        case (N):
%ROWS%
            _ => return
