{
  "patcher": {
    "fileversion": 1,
    "appversion": { "major": 8, "minor": 6, "revision": 0, "architecture": "x64", "modernui": 1 },
    "classnamespace": "box",
    "rect": [100, 100, 680, 440],
    "boxes": [
      { "box": { "id": "obj-0", "maxclass": "newobj", "text": "loadbang", "patching_rect": [40, 10, 60, 22] } },
      { "box": { "id": "obj-1", "maxclass": "message", "text": "script start", "patching_rect": [40, 42, 80, 22] } },
      { "box": { "id": "obj-2", "maxclass": "message", "text": "say One two three four", "patching_rect": [140, 42, 160, 22] } },
      { "box": { "id": "obj-3", "maxclass": "newobj", "text": "node.script kanti-m4l.js", "patching_rect": [40, 92, 160, 22] } },
      { "box": { "id": "obj-4", "maxclass": "newobj", "text": "route replace duration_ms", "patching_rect": [40, 134, 160, 22] } },
      { "box": { "id": "obj-4b", "maxclass": "newobj", "text": "prepend replace", "patching_rect": [40, 170, 100, 22] } },
      { "box": { "id": "obj-5", "maxclass": "newobj", "text": "buffer~ kanti_voice", "patching_rect": [40, 206, 130, 22] } },
      { "box": { "id": "obj-5b", "maxclass": "message", "text": "0", "patching_rect": [185, 240, 29, 22] } },
      { "box": { "id": "obj-5c", "maxclass": "newobj", "text": "sig~ 1.", "patching_rect": [240, 240, 50, 22] } },
      { "box": { "id": "obj-6", "maxclass": "newobj", "text": "groove~ kanti_voice", "patching_rect": [220, 282, 130, 22] } },
      { "box": { "id": "obj-7", "maxclass": "newobj", "text": "plugout~", "patching_rect": [220, 336, 60, 22] } }
    ],
    "lines": [
      { "patchline": { "source": ["obj-0", 0], "destination": ["obj-1", 0] } },
      { "patchline": { "source": ["obj-1", 0], "destination": ["obj-3", 0] } },
      { "patchline": { "source": ["obj-2", 0], "destination": ["obj-3", 0] } },
      { "patchline": { "source": ["obj-3", 0], "destination": ["obj-4", 0] } },
      { "patchline": { "source": ["obj-4", 0], "destination": ["obj-4b", 0] } },
      { "patchline": { "source": ["obj-4b", 0], "destination": ["obj-5", 0] } },
      { "patchline": { "source": ["obj-5", 1], "destination": ["obj-5b", 0] } },
      { "patchline": { "source": ["obj-5b", 0], "destination": ["obj-6", 0] } },
      { "patchline": { "source": ["obj-5c", 0], "destination": ["obj-6", 0] } },
      { "patchline": { "source": ["obj-6", 0], "destination": ["obj-7", 0] } },
      { "patchline": { "source": ["obj-6", 0], "destination": ["obj-7", 1] } }
    ]
  }
}
