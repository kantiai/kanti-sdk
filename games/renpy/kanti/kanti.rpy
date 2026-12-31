# Kanti Tiny for Ren'Py 8: your characters talk, offline.
# https://kantiai.com/?utm_source=renpy
#
# Everybody speaks:   define config.all_character_callbacks = [ kanti.talks ]
# Only one:           define e = Character("Eileen", callback=kanti.talks)

init -100 python in kanti:
    _constant = True
    import importlib.util, os
    from store import config, renpy, build, DynamicDisplayable, _preferences

    # A plain Python module: threads and libraries stay out of saves and rollback.
    _spec = importlib.util.spec_from_file_location("kanti_talker", os.path.join(config.gamedir, "kanti", "talker.py"))
    _module = importlib.util.module_from_spec(_spec)
    _spec.loader.exec_module(_module)
    _talker = _module.Talker()

    talks = _talker.talks
    speak = _talker.speak
    stop = _talker.stop
    speaking = _talker.speaking
    loudness = _talker.loudness

    def Mouth(*images, who=None):
        """One of these pictures, from shut to wide open, by how loud the voice is right now."""
        def pick(st, at):
            level = loudness(who)
            return renpy.displayable(images[min(int(level * len(images)), len(images) - 1)]), .04
        return DynamicDisplayable(pick)

    renpy.music.register_channel("kanti", mixer="voice", loop=False)
    config.periodic_callbacks.append(_talker.update)

    # Auto mode waits for the voice if the player has that switched on.
    _afm = config.afm_callback
    def _wait():
        if _preferences.wait_voice and speaking():
            return False
        return _afm() if _afm else True
    config.afm_callback = _wait

    # The library must stay a normal file in the finished game.
    build.classify("game/kanti/**.rpy", None)
    build.classify("game/kanti/**", "all")
    build.documentation("game/kanti/LICENSE")
    build.documentation("game/kanti/NOTICE")
    build.documentation("game/kanti/CMUDICT-LICENSE")
