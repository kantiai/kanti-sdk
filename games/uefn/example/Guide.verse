using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }

guide := class(creative_device):
    @editable
    Lines : kanti_lines = kanti_lines{}
    @editable
    Mouth : creative_prop = creative_prop{}

    OnBegin<override>()<suspends>:void =
        spawn{Animate()}
        Lines.PlayLine(2)

    Animate()<suspends>:void =
        loop:
            Level := Lines.Loudness.Await()
            if (Mouth.IsValid[]):
                Pose := Mouth.GetTransform()
                Jaw := transform{
                    Translation := Pose.Translation
                    Rotation := Pose.Rotation
                    Scale := vector3{X:=1.0, Y:=1.0, Z:=0.1 + Level}
                }
                if (Mouth.TeleportTo[Jaw]) {}
