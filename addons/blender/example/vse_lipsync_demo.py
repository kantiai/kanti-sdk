"""Blender headless example: creates a VSE text strip, converts it to voice, and bakes lip-sync."""
import os
import sys
import bpy

addon_parent = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if addon_parent not in sys.path:
    sys.path.insert(0, addon_parent)

import kanti_tts

kanti_tts.register()
scene = bpy.context.scene
if not scene.sequence_editor:
    scene.sequence_editor_create()
strips = scene.sequence_editor.strips if hasattr(scene.sequence_editor, "strips") else scene.sequence_editor.sequences
try:
    tstrip = strips.new_effect(name="Line1", type="TEXT", channel=1, frame_start=1, length=60)
except TypeError:
    tstrip = strips.new_effect(name="Line1", type="TEXT", channel=1, frame_start=1, frame_end=60)
tstrip.text = "Welcome to Blender with Kanti Tiny."
tstrip.select = True
bpy.ops.kanti.text_strips_to_voice()
print("Strips:", [(s.name, s.type, s.frame_start) for s in strips])
kanti_tts.unregister()
