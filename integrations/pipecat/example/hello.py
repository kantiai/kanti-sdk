"""Hear Kanti in a Pipecat pipeline. No key, no browser.

    pip install pipecat-kanti
    python hello.py

The sound lands in hello.wav.
"""

import asyncio
import wave

from pipecat.frames.frames import EndFrame, TTSAudioRawFrame, TTSSpeakFrame
from pipecat.pipeline.pipeline import Pipeline
from pipecat.pipeline.worker import PipelineWorker
from pipecat.processors.frame_processor import FrameProcessor
from pipecat.workers.runner import WorkerRunner
from pipecat_kanti import KantiTTSService


class SaveWav(FrameProcessor):
    """Stands in for the speaker."""

    def __init__(self, path: str):
        super().__init__()
        self._wav = wave.open(path, "wb")
        self._wav.setparams((1, 2, 24000, 0, "NONE", ""))

    async def process_frame(self, frame, direction):
        await super().process_frame(frame, direction)
        if isinstance(frame, TTSAudioRawFrame):
            self._wav.writeframes(frame.audio)
        elif isinstance(frame, EndFrame):
            self._wav.close()
        await self.push_frame(frame, direction)


async def main():
    worker = PipelineWorker(Pipeline([KantiTTSService(), SaveWav("hello.wav")]))
    runner = WorkerRunner()
    await runner.add_workers(worker)
    await worker.queue_frames(
        [TTSSpeakFrame("Hello, I am your bot. My voice fits in 254 kilobytes."), EndFrame()]
    )
    await runner.run()
    print("Wrote hello.wav")


if __name__ == "__main__":
    asyncio.run(main())
