# Give your track a voice

Type a line, play a note, and Max or Ableton Live says it. The whole voice is inside one small file. It works without the internet, an account or a key.

![Kanti Voice in Max](preview.png)

## In Ableton Live

1. Download [Kanti-Voice.amxd](https://github.com/kantiai/kanti-voice-max/releases/latest/download/Kanti-Voice.amxd).
2. Drop it on a MIDI track. It needs Max for Live with Max 9.
3. Type a line and play any note.

The voice is an instrument, so vocoders, delays and loopers come after it as usual.

## In Max 9

Unpack [kanti-voice-max-package.zip](https://github.com/kantiai/kanti-voice-max/releases/latest/download/kanti-voice-max-package.zip) into `Documents/Max 9/Packages`, or clone it there:

```sh
cd ~/Documents/"Max 9"/Packages && git clone https://github.com/kantiai/kanti-voice-max "Kanti Voice"
```

Make a `kanti.say` object and send it a message:

```
say "Doors open at 7:30 PM. Bring a friend."
```

| Outlet | What comes out |
|---|---|
| left | the voice, as a signal |
| middle | the sentence that starts now, for subtitles or lights |
| right | a bang at the end |

`stop` stops it. Right-click the object and choose Open Help for a patch with examples. In a message box, keep the quotes: without them Max drops the full stop after a number.

## Good to know

- The voice is Kanti Tiny: English, 262 KB, 24 kHz. Hear it at [kantiai.com](https://kantiai.com/?utm_source=max-package).
- Long texts start at once, because it makes one sentence at a time.
- Each change is tested in Max 9 on Windows: [the tests](https://github.com/kantiai/kanti-voice-max/actions).

Apache-2.0. The licence files are in this folder.
