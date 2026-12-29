init python:
    import kanti_renpy
    def play_kanti(wav):
        renpy.music.play(AudioData(wav, "guide.wav"), channel="voice", loop=False)
    def kanti_mouth(v):
        store.mouth_level = v
    # Keep native handles and futures out of save data.
    kanti_renpy.guide = kanti_renpy.KantiSay(play_kanti, kanti_mouth)

default mouth_level = 0.0
screen talking_guide():
    timer 0.04 repeat True action Function(kanti_renpy.guide.update)
    add Solid("#fdb452", xysize=(240, 220)) align (0.5, 0.4)
    add Solid("#232434", xysize=(70, int(6 + 50 * mouth_level))) align (0.5, 0.45)
label kanti_demo:
    show screen talking_guide
    $ kanti_renpy.guide.speak("The ferry leaves at six.")
    "Guide" "The ferry leaves at six."
    hide screen talking_guide
    return
