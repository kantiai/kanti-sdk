# Kanti Text to Speech for ComfyUI

**Type a line, press Run, get a voiceover.** The whole English voice is 254 KB and comes with the node. It runs on the CPU, so your graphics card keeps its memory for pictures and video.

[![Kanti Text to Speech in ComfyUI](https://raw.githubusercontent.com/kantiai/ComfyUI-Kanti/main/assets/card.png)](https://kantiai.com/?utm_source=comfyui&utm_medium=listing)

[Type your own sentence and hear it](https://kantiai.com/?utm_source=comfyui&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

In ComfyUI Manager, choose **Install via Git URL** and paste `https://github.com/kantiai/ComfyUI-Kanti`. Or by hand:

```sh
cd ComfyUI/custom_nodes
git clone https://github.com/kantiai/ComfyUI-Kanti
pip install -r ComfyUI-Kanti/requirements.txt
```

Restart ComfyUI.

## Use it

Open **Templates**, choose **ComfyUI-Kanti**, then **Kanti voiceover**, and press **Run**. Or double-click the canvas and type `kanti`.

![The node in the ComfyUI editor](https://raw.githubusercontent.com/kantiai/ComfyUI-Kanti/main/assets/screenshot.png)

The output is a normal `AUDIO`, so it goes into Save Audio, Preview Audio, Create Video, or any node that takes sound.

- **text**: English text of any length.
- **seed**: changes the delivery a little. The same text and seed always give the same audio.

## Good to know

- No model to download, no API key, no account.
- 24 kHz mono.
- Tested with ComfyUI 0.50.0 on Python 3.13, on the CPU.

Need a voice of your own? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=comfyui&utm_medium=listing).

## Licence

Apache-2.0, for this node and for the voice.
