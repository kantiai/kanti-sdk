"""Kanti Tiny Voice add-on for Blender: VSE text strip to voice + loudness lip-sync keyframes."""
bl_info = {
    "name": "Kanti Tiny Voice",
    "author": "Kanti AI",
    "version": (1, 0, 0),
    "blender": (4, 2, 0),
    "location": "Video Sequencer > Sidebar > Kanti Tiny",
    "description": "English text to speech in 254 KB, engine included. Turns VSE text strips into offline voice strips and bakes loudness lip-sync keyframes.",
    "category": "Sequencer",
}

import os
import struct
import tempfile
import bpy
from bpy.props import BoolProperty, FloatProperty, IntProperty, StringProperty

from .kanti_engine import DEFAULT_SEED, SAMPLE_RATE, KantiEmptyTextError, KantiEngine
from .lipsync import compute_mouth_envelope

_ENGINE = None


def get_engine():
    global _ENGINE
    if _ENGINE is None:
        _ENGINE = KantiEngine()
    return _ENGINE


def _get_strips(seq_editor):
    """Compatible with Blender 4.2-4.5 (.sequences) and Blender 5.x (.strips)."""
    if hasattr(seq_editor, "strips"):
        return seq_editor.strips
    return seq_editor.sequences


def _output_wav_path(scene, base_name):
    safe = "".join(c if c.isalnum() or c in "-_" else "_" for c in base_name)[:40] or "kanti_voice"
    if bpy.data.filepath:
        out_dir = os.path.join(os.path.dirname(bpy.data.filepath), "kanti_audio")
    else:
        out_dir = os.path.join(tempfile.gettempdir(), "kanti_blender_audio")
    os.makedirs(out_dir, exist_ok=True)
    return os.path.join(out_dir, f"{safe}.wav")


def _encode_wav_from_pcm(pcm, sample_rate=SAMPLE_RATE):
    data_bytes = len(pcm) * 2
    hdr = struct.pack(
        "<4sI4s4sIHHIIHH4sI",
        b"RIFF", 36 + data_bytes, b"WAVE", b"fmt ", 16,
        1, 1, sample_rate, sample_rate * 2, 2, 16, b"data", data_bytes,
    )
    return hdr + struct.pack(f"<{len(pcm)}h", *pcm)


def _write_wav_bytes(path, wav_bytes):
    with open(path, "wb") as f:
        f.write(wav_bytes)


def bake_lipsync_to_object(obj, envelope, start_frame, shape_key_name="", amplitude=1.0):
    """Insert lip-sync keyframes from envelope onto a shape key or custom property."""
    if obj is None or not envelope:
        return 0
    count = 0
    target_key = None
    if obj.type == "MESH" and obj.data and obj.data.shape_keys:
        keys = obj.data.shape_keys.key_blocks
        if shape_key_name and shape_key_name in keys:
            target_key = keys[shape_key_name]
        elif len(keys) > 1:
            target_key = keys[1]

    if target_key is not None:
        for i, val in enumerate(envelope):
            frame = int(start_frame) + i
            target_key.value = max(0.0, min(1.0, val * amplitude))
            target_key.keyframe_insert(data_path="value", frame=frame)
            count += 1
        return count

    obj["kanti_mouth_open"] = 0.0
    for i, val in enumerate(envelope):
        frame = int(start_frame) + i
        obj["kanti_mouth_open"] = float(max(0.0, min(1.0, val * amplitude)))
        obj.keyframe_insert(data_path='["kanti_mouth_open"]', frame=frame)
        count += 1
    return count


class KantiProperties(bpy.types.PropertyGroup):
    text: StringProperty(
        name="Line",
        description="English text to synthesize with Kanti Tiny",
        default="Welcome to the scene.",
    )
    seed: IntProperty(
        name="Seed",
        description="Deterministic synthesis seed",
        default=DEFAULT_SEED,
    )
    sound_channel: IntProperty(
        name="Audio Channel",
        description="VSE channel for generated sound strips",
        default=2,
        min=1,
        max=128,
    )
    bake_lipsync: BoolProperty(
        name="Bake Lip-Sync Keyframes",
        description="Keyframe mouth openness from synthesized loudness on the active object",
        default=True,
    )
    shape_key_name: StringProperty(
        name="Shape Key",
        description="Optional mesh shape key name (falls back to kanti_mouth_open custom property)",
        default="",
    )
    lipsync_smoothing: FloatProperty(
        name="Smoothing",
        description="Temporal smoothing factor for lip movement keyframes",
        default=0.35,
        min=0.0,
        max=0.9,
    )
    lipsync_amplitude: FloatProperty(
        name="Amplitude",
        description="Multiplier for mouth openness",
        default=1.0,
        min=0.1,
        max=2.0,
    )


class KANTI_OT_text_strips_to_voice(bpy.types.Operator):
    bl_idname = "kanti.text_strips_to_voice"
    bl_label = "Text Strips to Voice"
    bl_description = "Synthesize selected VSE Text Strips into offline 24 kHz WAV sound strips and optional lip-sync keyframes"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        scene = context.scene
        if not scene.sequence_editor:
            scene.sequence_editor_create()
        strips = _get_strips(scene.sequence_editor)
        selected_text = [s for s in strips if s.type == "TEXT" and s.select]
        if not selected_text:
            selected_text = [s for s in strips if s.type == "TEXT"]
        if not selected_text:
            self.report({"WARNING"}, "No VSE Text strips found in the scene.")
            return {"CANCELLED"}

        props = scene.kanti_props
        engine = get_engine()
        fps = scene.render.fps / float(scene.render.fps_base or 1.0)
        created = 0
        baked_keys = 0

        for idx, tstrip in enumerate(selected_text):
            raw_text = (tstrip.text or "").strip()
            if not raw_text:
                continue
            try:
                pcm = engine.say(raw_text, seed=int(props.seed))
            except KantiEmptyTextError:
                continue
            wav = _encode_wav_from_pcm(pcm)
            wav_path = _output_wav_path(scene, f"{tstrip.name}_{idx}")
            _write_wav_bytes(wav_path, wav)
            start_frame = int(tstrip.frame_start)
            channel = max(1, int(props.sound_channel))
            strips.new_sound(
                name=f"Kanti_{tstrip.name}",
                filepath=wav_path,
                channel=channel,
                frame_start=start_frame,
            )
            created += 1

            if props.bake_lipsync and context.active_object is not None:
                env = compute_mouth_envelope(
                    pcm,
                    fps=fps,
                    sample_rate=SAMPLE_RATE,
                    smoothing=props.lipsync_smoothing,
                )
                baked_keys += bake_lipsync_to_object(
                    context.active_object,
                    env,
                    start_frame=start_frame,
                    shape_key_name=props.shape_key_name,
                    amplitude=props.lipsync_amplitude,
                )

        self.report({"INFO"}, f"Kanti Tiny created {created} voice strip(s) and {baked_keys} lip-sync keyframe(s).")
        return {"FINISHED"}


class KANTI_OT_speak_line(bpy.types.Operator):
    bl_idname = "kanti.speak_line"
    bl_label = "Insert Spoken Strip"
    bl_description = "Generate a Kanti Tiny voice strip at the current frame"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        scene = context.scene
        props = scene.kanti_props
        if not props.text.strip():
            self.report({"ERROR"}, "Text to speak must not be empty.")
            return {"CANCELLED"}
        if not scene.sequence_editor:
            scene.sequence_editor_create()
        strips = _get_strips(scene.sequence_editor)
        engine = get_engine()
        pcm = engine.say(props.text, seed=int(props.seed))
        wav = _encode_wav_from_pcm(pcm)
        start_frame = int(scene.frame_current)
        wav_path = _output_wav_path(scene, f"kanti_frame_{start_frame}")
        _write_wav_bytes(wav_path, wav)
        strips.new_sound(
            name=f"Kanti_{start_frame}",
            filepath=wav_path,
            channel=max(1, int(props.sound_channel)),
            frame_start=start_frame,
        )
        if props.bake_lipsync and context.active_object is not None:
            fps = scene.render.fps / float(scene.render.fps_base or 1.0)
            env = compute_mouth_envelope(pcm, fps=fps, smoothing=props.lipsync_smoothing)
            bake_lipsync_to_object(
                context.active_object,
                env,
                start_frame=start_frame,
                shape_key_name=props.shape_key_name,
                amplitude=props.lipsync_amplitude,
            )
        return {"FINISHED"}


class KANTI_PT_sequencer_panel(bpy.types.Panel):
    bl_label = "Kanti Tiny Voice"
    bl_idname = "KANTI_PT_sequencer_panel"
    bl_space_type = "SEQUENCE_EDITOR"
    bl_region_type = "UI"
    bl_category = "Kanti Tiny"

    def draw(self, context):
        layout = self.layout
        props = context.scene.kanti_props
        layout.operator("kanti.text_strips_to_voice", icon="SPEAKER")
        layout.separator()
        layout.prop(props, "text")
        layout.prop(props, "sound_channel")
        layout.prop(props, "bake_lipsync")
        if props.bake_lipsync:
            layout.prop(props, "shape_key_name")
            layout.prop(props, "lipsync_smoothing")
            layout.prop(props, "lipsync_amplitude")
        layout.prop(props, "seed")
        layout.operator("kanti.speak_line", icon="PLAY_SOUND")


CLASSES = (
    KantiProperties,
    KANTI_OT_text_strips_to_voice,
    KANTI_OT_speak_line,
    KANTI_PT_sequencer_panel,
)


def register():
    for cls in CLASSES:
        bpy.utils.register_class(cls)
    bpy.types.Scene.kanti_props = bpy.props.PointerProperty(type=KantiProperties)


def unregister():
    del bpy.types.Scene.kanti_props
    for cls in reversed(CLASSES):
        bpy.utils.unregister_class(cls)
