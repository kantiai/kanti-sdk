"""Hear a LiveKit agent speak. No key, no server, no room.

    pip install livekit-plugins-kanti
    python hello.py

A real AgentSession says one line and the sound lands in hello.wav.
"""

import asyncio
import wave

from livekit.agents import Agent, AgentSession
from livekit.agents.voice import io
from livekit.plugins import kanti


class WavOutput(io.AudioOutput):
    """Stands in for the room: it writes what the agent says to a file."""

    def __init__(self, path: str) -> None:
        super().__init__(
            label="wav", capabilities=io.AudioOutputCapabilities(pause=False), sample_rate=24000
        )
        self._wav = wave.open(path, "wb")
        self._wav.setparams((1, 2, 24000, 0, "NONE", ""))
        self._seconds = 0.0

    async def capture_frame(self, frame) -> None:
        await super().capture_frame(frame)
        self._wav.writeframes(bytes(frame.data))
        self._seconds += frame.duration

    def flush(self) -> None:
        super().flush()
        if self._seconds:
            seconds, self._seconds = self._seconds, 0.0
            self.on_playback_finished(playback_position=seconds, interrupted=False)

    def clear_buffer(self) -> None:
        self.flush()

    def close(self) -> None:
        self._wav.close()


async def main() -> None:
    session = AgentSession(tts=kanti.TTS())
    output = WavOutput("hello.wav")
    session.output.audio = output
    await session.start(Agent(instructions="You are friendly."))
    await session.say("Hello, I am your agent. My voice fits in 254 kilobytes.")
    await session.aclose()
    output.close()
    print("Wrote hello.wav")


if __name__ == "__main__":
    asyncio.run(main())
