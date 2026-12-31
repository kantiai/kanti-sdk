"""Kanti Tiny for ComfyUI: type a line, get speech. Runs on the CPU, no model to download."""

import kanti_tts
import torch
from comfy_api.latest import IO, ComfyExtension
from typing_extensions import override


class KantiSpeech(IO.ComfyNode):
    """Text in, AUDIO out."""

    @classmethod
    def define_schema(cls) -> IO.Schema:
        return IO.Schema(
            node_id="KantiSpeech",
            display_name="Kanti Text to Speech",
            category="audio",
            search_aliases=["tts", "voice", "speak", "voiceover", "narration", "text to speech"],
            description="English speech from a 254 KB voice, on the CPU. "
            "The voice is part of the node, so there is no model to download.",
            inputs=[
                IO.String.Input(
                    "text",
                    multiline=True,
                    default="Hello, I am Kanti.",
                    tooltip="English text to say.",
                ),
                IO.Int.Input(
                    "seed",
                    default=kanti_tts.DEFAULT_SEED,
                    min=0,
                    max=0xFFFFFFFF,
                    control_after_generate=IO.ControlAfterGenerate.fixed,
                    tooltip="The same text and seed always give the same audio.",
                ),
            ],
            outputs=[IO.Audio.Output()],
        )

    @classmethod
    def execute(cls, text: str, seed: int) -> IO.NodeOutput:
        samples = torch.tensor(kanti_tts.say(text, seed), dtype=torch.float32) / 32768
        return IO.NodeOutput(
            {"waveform": samples.reshape(1, 1, -1), "sample_rate": kanti_tts.sample_rate}
        )


class KantiExtension(ComfyExtension):
    @override
    async def get_node_list(self) -> list[type[IO.ComfyNode]]:
        return [KantiSpeech]


async def comfy_entrypoint() -> KantiExtension:
    return KantiExtension()
