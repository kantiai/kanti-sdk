"""Speak a model's answer while the model is still writing it."""

import logging
import re
from collections.abc import AsyncIterator

import kanti_tts

from .voice import DEFAULT_SEED, pcm_blocks

logger = logging.getLogger(__name__)

# A sentence ends at . ! or ? followed by a space, but not after "Dr." and the like.
_END = re.compile(
    r"(?<!\bDr\.)(?<!\bMr\.)(?<!\bMs\.)(?<!\bMrs\.)(?<!\bSt\.)(?<!\bvs\.)(?<=[.!?])\s+|\n+"
)


async def _say(sentence: str, seed: int) -> AsyncIterator[bytes]:
    try:
        async for block in pcm_blocks(sentence, seed):
            yield block
    except kanti_tts.TextError:
        logger.warning("nothing to say in %r", sentence)


async def speech_stream(
    text: AsyncIterator[str], *, seed: int = DEFAULT_SEED
) -> AsyncIterator[bytes]:
    """Turn streamed text into 24 kHz mono signed 16-bit PCM, sentence by sentence.

    Works in a chain:

        chain = model | StrOutputParser() | RunnableGenerator(speech_stream)
    """
    buffer = ""
    async for chunk in text:
        buffer += chunk
        *sentences, buffer = _END.split(buffer)
        for sentence in sentences:
            if sentence.strip():
                async for block in _say(sentence, seed):
                    yield block
    if buffer.strip():
        async for block in _say(buffer, seed):
            yield block
