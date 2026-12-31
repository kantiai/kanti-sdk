"""Runs real Pipecat pipelines. No key and no network."""

import asyncio
import unittest

from pipecat.frames.frames import (
    EndFrame,
    InterruptionFrame,
    TTSAudioRawFrame,
    TTSSpeakFrame,
    TTSStartedFrame,
    TTSStoppedFrame,
    TTSTextFrame,
    TTSUpdateSettingsFrame,
)
from pipecat.pipeline.pipeline import Pipeline
from pipecat.pipeline.worker import PipelineWorker
from pipecat.processors.frame_processor import FrameProcessor
from pipecat.workers.runner import WorkerRunner
from pipecat_kanti import KantiTTSService
from reference import EXPECTED, SENTENCES, line


class Collect(FrameProcessor):
    """Keeps what the voice sends down the pipeline."""

    def __init__(self):
        super().__init__()
        self.frames = []

    async def process_frame(self, frame, direction):
        await super().process_frame(frame, direction)
        self.frames.append(frame)
        await self.push_frame(frame, direction)

    def of(self, kind):
        return [f for f in self.frames if isinstance(f, kind)]

    def pcm(self):
        return b"".join(f.audio for f in self.of(TTSAudioRawFrame))


async def run(frames, tts=None):
    sink = Collect()
    worker = PipelineWorker(Pipeline([tts or KantiTTSService(), sink]))
    runner = WorkerRunner(handle_sigint=False)
    await runner.add_workers(worker)
    await worker.queue_frames([*frames, EndFrame()])
    await asyncio.wait_for(runner.run(), 60)
    return sink


class KantiInPipecat(unittest.IsolatedAsyncioTestCase):
    async def test_reference_sentences(self):
        sink = await run([TTSSpeakFrame(s) for s in SENTENCES])
        spoken = {}
        for f in sink.of(TTSAudioRawFrame):
            self.assertEqual((f.sample_rate, f.num_channels), (24000, 1))
            spoken.setdefault(f.context_id, bytearray()).extend(f.audio)
        self.assertEqual([line(i, p) for i, p in enumerate(spoken.values(), 1)], EXPECTED)
        self.assertEqual(len(sink.of(TTSStartedFrame)), 50)
        self.assertEqual(len(sink.of(TTSStoppedFrame)), 50)
        self.assertEqual("".join(f.text for f in sink.of(TTSTextFrame)), "".join(SENTENCES))

    async def test_nothing_to_say(self):
        errors = []
        voice = KantiTTSService()
        voice.add_event_handler("on_error", lambda _, error: errors.append(error))
        sink = await run([TTSSpeakFrame("\U0001f44d"), TTSSpeakFrame(SENTENCES[0])], voice)
        silence = bytes(4800)
        self.assertEqual(sink.pcm()[:4800], silence)
        self.assertEqual(line(1, sink.pcm()[4800:]), EXPECTED[0])
        self.assertEqual(errors, [])

    async def test_seed_changes_while_running(self):
        sink = await run(
            [
                TTSUpdateSettingsFrame(delta=KantiTTSService.Settings(seed=7)),
                TTSSpeakFrame(SENTENCES[0]),
            ]
        )
        self.assertNotEqual(line(1, sink.pcm()), EXPECTED[0])
        self.assertGreater(len(sink.pcm()), 24000)

    async def test_interruption_stops_the_speech(self):
        long = "This answer goes on and on and on. " * 200
        sink = Collect()
        worker = PipelineWorker(Pipeline([KantiTTSService(), sink]))
        runner = WorkerRunner(handle_sigint=False)
        await runner.add_workers(worker)
        await worker.queue_frames([TTSSpeakFrame(long, append_to_context=False)])

        async def interrupt():
            while not sink.of(TTSAudioRawFrame):
                await asyncio.sleep(0.005)
            await worker.queue_frame(InterruptionFrame())
            while not sink.of(InterruptionFrame):
                await asyncio.sleep(0.005)
            heard = len(sink.pcm())
            await worker.queue_frames([TTSSpeakFrame(SENTENCES[0]), EndFrame()])
            return heard

        heard, _ = await asyncio.wait_for(asyncio.gather(interrupt(), runner.run()), 60)
        after = sink.pcm()[heard:]
        self.assertEqual(line(1, after), EXPECTED[0])


if __name__ == "__main__":
    unittest.main()
