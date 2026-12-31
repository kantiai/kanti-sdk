# Your installation can speak

One component for TouchDesigner: send it a sentence and the voice comes out as a CHOP, live, while your frames keep running. It works without the internet, an account or a key.

![Kanti Voice for TouchDesigner](preview.png)

## Install

1. Download [kanti-voice-touchdesigner.zip](https://github.com/kantiai/kanti-voice-touchdesigner/releases/latest/download/kanti-voice-touchdesigner.zip) and unpack it next to your project.
2. In TouchDesigner open Dialogs > Textport and paste this line, with your own path:

```python
import runpy; runpy.run_path(r"C:/shows/kanti-voice-touchdesigner/kanti_td.py")
```

It builds the component `/project1/kanti` and says "Kanti is ready."

## Use

From any script, button or sensor:

```python
op.Kanti.Say("Doors open in five minutes. Please find your seat.")
op.Kanti.Stop()
op.Kanti.Line        # the sentence that is heard now, for subtitles
```

- The voice leaves the component as a 24 kHz channel, `voice`, ready for an Audio Spectrum CHOP or your own visuals.
- The speakers are inside the component. Delete `speakers` if you send the sound elsewhere.
- The sound is made on its own thread, so a long text does not stop your frames.

## Good to know

- The voice is Kanti Tiny: English, small. Hear it at [kantiai.com](https://kantiai.com/?utm_source=touchdesigner).
- Each change is tested on Mac and Windows with the Python version of TouchDesigner, outside TouchDesigner itself: [the tests](https://github.com/kantiai/kanti-voice-touchdesigner/actions).

Apache-2.0. The licence files are in this folder.
