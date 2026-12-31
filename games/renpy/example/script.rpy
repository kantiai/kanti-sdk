# A whole small game. Copy the folder kanti next to this file, into the folder game of an empty project.

define config.all_character_callbacks = [ kanti.talks ]
define captain = Character("The captain", cb_who="captain")

image harbour = Solid("#172a3a")
init python:
    def open_by(height):
        return Fixed(Solid("#242136", xysize=(80, height), yalign=.5), xysize=(80, 66))

image captain = Fixed(
    "captain.png",
    Transform(kanti.Mouth(open_by(6), open_by(24), open_by(44), open_by(66), who="captain"), pos=(110, 187)),
    xysize=(300, 315))

label start:
    scene harbour
    show captain at truecenter
    captain "Welcome aboard. The {b}ferry{/b} leaves at six."
    captain "The lighthouse is straight ahead."
    extend " Mind the third step."
    "The captain looks at the sea."
    return
