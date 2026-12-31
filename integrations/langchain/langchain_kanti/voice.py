"""The one place where the voice is chosen and run."""

import asyncio
import contextlib
import threading
from collections.abc import AsyncIterator

import kanti_tts

MODEL = "kanti-tiny"
SAMPLE_RATE = kanti_tts.sample_rate
DEFAULT_SEED = kanti_tts.DEFAULT_SEED


class _Stopped(Exception):
    """The listener left before the speech was finished."""


async def pcm_blocks(text: str, seed: int = DEFAULT_SEED) -> AsyncIterator[bytes]:
    """Yield signed 16-bit mono PCM while a worker thread makes it.

    Raises kanti_tts.TextError when the text has nothing to say in English.
    """
    loop = asyncio.get_running_loop()
    queue: asyncio.Queue[bytes | BaseException | None] = asyncio.Queue()
    stopped = threading.Event()

    def put(item: bytes | BaseException | None) -> None:
        # The loop can be closed while the last sentence is still being made.
        with contextlib.suppress(RuntimeError):
            loop.call_soon_threadsafe(queue.put_nowait, item)

    def on_samples(block) -> None:
        if stopped.is_set():
            raise _Stopped
        put(block.tobytes())

    def work() -> None:
        try:
            kanti_tts.stream(text, on_samples, seed)
        except _Stopped:
            return
        except BaseException as exc:
            put(exc)
        else:
            put(None)

    loop.run_in_executor(None, work)
    try:
        while (item := await queue.get()) is not None:
            if isinstance(item, BaseException):
                raise item
            yield item
    finally:
        stopped.set()
