# Runs in the real Ren'Py, with silent sound and no window: 50 sentences, then the whole example by itself in auto mode.
init 500 python:
    import os, time
    kanti_said, kanti_seen, kanti_began = [], {}, time.time()
    kanti_render = kanti._talker.render
    def kanti_note(text, seed):
        kanti_said.append(text)
        line = kanti_render(text, seed)
        kanti_seen["seconds"] = kanti_seen.get("seconds", 0) + len(line[1]) / 24000
        return line
    def kanti_picture():
        renpy.screenshot(os.environ["KANTI_PICTURE"])  # its True would end the line
    def kanti_watch():
        assert time.time() - kanti_began < 90, "too slow"
        level = kanti.loudness("captain")
        kanti_seen["peak"] = max(kanti_seen.get("peak", 0), level)
        kanti_seen["others"] = max(kanti_seen.get("others", 0), kanti.loudness("somebody else"))
        if level > .6 and "picture" not in kanti_seen and os.environ.get("KANTI_PICTURE") and renpy.count_displayables_in_layer("master") > 1:
            kanti_seen["picture"] = True
            renpy.invoke_in_main_thread(kanti_picture)
    config.periodic_callbacks.append(kanti_watch)

label splashscreen:
    python:
        folder = os.environ["KANTI_TEST"]
        texts, expected = [open(os.path.join(folder, n)).read().splitlines() for n in ("sentences.txt", "expected.txt")]
        for i, text in enumerate(texts):
            wav, samples = kanti_render(text, 0x5EED1234)
            h = 2166136261
            for b in wav[44:]: h = (h ^ b) * 16777619 & 0xffffffff
            assert expected[i] == "%d %d %d" % (i + 1, len(samples), h), text
        kanti._talker.render = kanti_note

        kanti.speak("This line is cut short.")
        while not kanti.loudness(): renpy.pause(.02)
        kanti.stop()
        assert not kanti.speaking() and kanti.loudness() == 0
        kanti.speak("...")
        assert not kanti.speaking()
        del kanti_said[:]
        kanti_seen.clear()

        _preferences.afm_enable, _preferences.afm_time, _preferences.wait_voice, _preferences.text_cps = True, .01, True, 0
        kanti_began = time.time()
    call start
    python:
        took = time.time() - kanti_began
        assert kanti_said == ["Welcome aboard. The ferry leaves at six.", "The lighthouse is straight ahead.", " Mind the third step.", "The captain looks at the sea."], kanti_said
        assert kanti_seen["peak"] > .6 and kanti_seen["others"] == 0, kanti_seen
        assert took > kanti_seen["seconds"], (took, kanti_seen)
        with open(os.environ["KANTI_PROOF"], "w") as f:
            f.write("%s: 50/50, the example with %.1f s of speech played to its end in %.1f s, mouth peak %.2f, extend, tags, stop, blank text\n" % (renpy.version_string, kanti_seen["seconds"], took, kanti_seen["peak"]))
        renpy.quit()
