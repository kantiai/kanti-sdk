using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }

kanti_lines := class(creative_device):
    # Assign one Audio Player per WAV in this order.
    # 0 kt_0001_Mira.wav
    # 1 kt_0002_Theo.wav
    # 2 kt_0003_Mira.wav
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
            1 =>
                if (Player0 := Players[0]):
                    PlayClip(Player0, array{0.000,0.000,0.078,0.090,0.722,0.812,0.678,0.106,0.012,0.110,0.396,0.718,0.510,0.435,0.412,0.227,0.012,0.000,0.286,0.486,0.878,0.800,0.643,0.808,0.792,0.506,0.576,0.459,0.729,0.545,0.341,0.463,0.612,0.569,0.561,0.486,0.384,0.216,0.035,0.043,0.004,0.000,0.000,0.000,0.000,0.004}, 1.840000)
            2 =>
                if (Player1 := Players[1]):
                    PlayClip(Player1, array{0.000,0.000,0.145,0.122,0.741,0.863,0.329,0.031,0.012,0.706,0.714,0.702,0.655,0.678,0.784,0.722,0.529,0.047,0.039,0.004,0.125,0.537,0.729,0.698,0.647,0.498,0.384,0.149,0.016,0.024,0.008,0.000,0.000,0.000,0.000,0.000,0.020}, 1.456000)
            3 =>
                if (Player2 := Players[2]):
                    PlayClip(Player2, array{0.000,0.000,0.306,0.639,0.875,0.839,0.733,0.612,0.188,0.055,0.039,0.059,0.588,0.933,0.576,0.682,0.733,0.733,0.569,0.294,0.408,0.537,0.376,0.690,0.380,0.506,0.529,0.525,0.439,0.349,0.314,0.243,0.020,0.000,0.000,0.000,0.000,0.000,0.012,0.067}, 1.568000)
            _ => return
