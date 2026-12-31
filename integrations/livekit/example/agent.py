"""A LiveKit voice agent that speaks with Kanti.

    pip install "livekit-agents[deepgram,openai,silero]" livekit-plugins-kanti
    export LIVEKIT_URL=... LIVEKIT_API_KEY=... LIVEKIT_API_SECRET=...
    export DEEPGRAM_API_KEY=... OPENAI_API_KEY=...
    python agent.py console     # talk to it in this terminal
    python agent.py dev         # or in a LiveKit room

Only the ears and the brain need a key. The voice runs inside this program.
"""

from livekit.agents import Agent, AgentServer, AgentSession, JobContext, cli
from livekit.plugins import deepgram, kanti, openai, silero

server = AgentServer()


@server.rtc_session()
async def entrypoint(ctx: JobContext) -> None:
    session = AgentSession(
        stt=deepgram.STT(),
        llm=openai.LLM(),
        tts=kanti.TTS(),
        vad=silero.VAD.load(),
    )
    await session.start(
        room=ctx.room,
        agent=Agent(instructions="Answer in one or two short spoken sentences, without emojis."),
    )
    await session.generate_reply(instructions="Say hello and offer your help.")


if __name__ == "__main__":
    cli.run_app(server)
