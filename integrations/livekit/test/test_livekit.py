"""Runs the plugin inside LiveKit Agents. No key and no network."""

import asyncio
import unittest

from livekit.agents import tokenize, tts
from livekit.plugins import kanti
from reference import EXPECTED, SENTENCES, line


def speech(frame) -> bytes:
    """LiveKit ends every clip with 10 ms of silence. Take that off."""
    pcm = bytes(frame.data)
    assert pcm.endswith(bytes(480))
    return pcm[:-480]


class KantiInLiveKit(unittest.IsolatedAsyncioTestCase):
    async def test_reference_sentences(self):
        voice = kanti.TTS()
        self.assertEqual((voice.sample_rate, voice.num_channels), (24000, 1))
        for i, sentence in enumerate(SENTENCES, 1):
            frame = await voice.synthesize(sentence).collect()
            self.assertEqual(line(i, speech(frame)), EXPECTED[i - 1])

    async def test_streamed_answer(self):
        # What AgentSession does with a voice: it wraps it and pushes words as the model writes.
        voice = tts.StreamAdapter(
            tts=kanti.TTS(), sentence_tokenizer=tokenize.blingfire.SentenceTokenizer()
        )
        heard = b""
        async with voice.stream() as stream:
            for word in " ".join(SENTENCES[:3]).split(" "):
                stream.push_text(word + " ")
            stream.end_input()
            async for event in stream:
                heard += bytes(event.frame.data)
        one_by_one = sum(int(e.split()[1]) for e in EXPECTED[:3])
        self.assertGreater(len(heard) // 2, one_by_one * 0.9)

    async def test_nothing_to_say(self):
        frame = await kanti.TTS().synthesize("\U0001f44d").collect()
        self.assertEqual(bytes(frame.data).strip(b"\0"), b"")

    async def test_leaving_early(self):
        async with kanti.TTS().synthesize("This goes on and on. " * 200) as stream:
            async for event in stream:
                self.assertGreater(event.frame.samples_per_channel, 0)
                break
        frame = await asyncio.wait_for(kanti.TTS().synthesize(SENTENCES[0]).collect(), 30)
        self.assertEqual(line(1, speech(frame)), EXPECTED[0])


if __name__ == "__main__":
    unittest.main()
