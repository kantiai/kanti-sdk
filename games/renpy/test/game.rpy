init 500 python:
        import os
        from renpy import arguments as test_args
        def reference_lines():
            test_args.takes_no_arguments("Kanti Tiny voice proof")
            root = os.environ["KANTI_TEST"]
            with open(root+"/sentences.txt") as f:
                texts = f.read().splitlines()
            with open(root+"/expected.txt") as f:
                expected = f.read().splitlines()
            assert len(texts) == len(expected) == 50
            for i, line in enumerate(texts):
                raw = kanti_renpy.say(line).result()
                h = 2166136261
                for b in raw:
                    h = ((h ^ b)*16777619) & 0xffffffff
                assert expected[i] == "%d %d %d" % (i+1,len(raw)//2,h)
            wav, samples = kanti_renpy.guide.speak("Welcome home.").result()
            assert wav.startswith(b"RIFF")
            renpy.invoke_in_new_context(kanti_renpy.guide.update, _clear_layers=False)
            with open(os.environ["KANTI_PROOF"],"w") as f:
                f.write("RenPy host 50/50 and AudioData")
        test_args.register_command("kanti_test", reference_lines, False)

label start:
    return
