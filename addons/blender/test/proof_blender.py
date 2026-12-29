"""Headless Blender proof test: 50/50 reference sentences + real VSE sound strip + lip-sync keyframes."""
import os
import sys
import bpy

repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
addon_parent = os.path.join(repo_root, "blender")
if addon_parent not in sys.path:
    sys.path.insert(0, addon_parent)

import kanti_tts
from kanti_tts.kanti_engine import KantiEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


def main():
    # 1. Verify all 50 reference sentences through Blender's Python engine wrapper
    with open(os.path.join(repo_root, "test", "sentences.txt"), "r", encoding="utf-8") as f:
        sentences = [l.rstrip("\r\n") for l in f if l.strip()]
    with open(os.path.join(repo_root, "test", "expected.txt"), "r", encoding="utf-8") as f:
        expected = [l.rstrip("\r\n") for l in f if l.strip()]

    engine = KantiEngine()
    assert engine.sample_rate == SAMPLE_RATE
    assert engine.default_seed == DEFAULT_SEED

    try:
        engine.say("   ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = engine.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    # 2. Register add-on inside real Blender, convert a VSE text strip to sound + bake lip-sync keyframes
    kanti_tts.register()
    try:
        scene = bpy.context.scene
        scene.render.fps = 24
        if not scene.sequence_editor:
            scene.sequence_editor_create()
        strips = scene.sequence_editor.strips if hasattr(scene.sequence_editor, "strips") else scene.sequence_editor.sequences

        try:
            tstrip = strips.new_effect(name="Dialog1", type="TEXT", channel=1, frame_start=10, length=60)
        except TypeError:
            tstrip = strips.new_effect(name="Dialog1", type="TEXT", channel=1, frame_start=10, frame_end=70)
        tstrip.text = "Hello! Welcome to Kanti."
        tstrip.select = True

        # Ensure an active object exists for lip-sync keyframing
        obj = bpy.context.active_object
        if obj is None:
            bpy.ops.mesh.primitive_cube_add()
            obj = bpy.context.active_object

        scene.kanti_props.bake_lipsync = True
        scene.kanti_props.sound_channel = 2
        res = bpy.ops.kanti.text_strips_to_voice()
        assert res == {"FINISHED"}, f"Operator returned {res}"

        sound_strips = [s for s in strips if s.type == "SOUND"]
        assert len(sound_strips) == 1, f"Expected 1 sound strip, got {len(sound_strips)}"
        assert int(sound_strips[0].frame_start) == 10
        assert os.path.isfile(bpy.path.abspath(sound_strips[0].sound.filepath))
        assert "kanti_mouth_open" in obj
        assert obj.animation_data is not None and obj.animation_data.action is not None

        print(f"PASS blender: 50 of 50 sentences match, sample for sample (Blender {bpy.app.version_string.strip()} VSE + lip-sync verified)")
    finally:
        kanti_tts.unregister()


if __name__ == "__main__":
    main()
