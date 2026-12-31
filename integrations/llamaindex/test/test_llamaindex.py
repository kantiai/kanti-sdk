"""A real LlamaIndex agent that calls the tool. No key and no network."""

import asyncio
import re
import wave

from llama_index.core.agent.workflow import FunctionAgent
from llama_index.core.base.llms.types import ChatMessage, TextBlock, ToolCallBlock
from llama_index.core.llms.mock import MockFunctionCallingLLM
from llama_index.core.tools.tool_spec.base import BaseToolSpec
from llama_index.tools.kanti import KantiToolSpec
from reference import EXPECTED, SENTENCES, line


def pcm(path) -> bytes:
    with wave.open(str(path)) as f:
        assert (f.getframerate(), f.getnchannels(), f.getsampwidth()) == (24000, 1, 2)
        return f.readframes(f.getnframes())


def test_class():
    assert BaseToolSpec.__name__ in [b.__name__ for b in KantiToolSpec.__mro__]


def test_tool_call_speaks_the_reference_sentences(tmp_path):
    (tool,) = KantiToolSpec(folder=tmp_path).to_tool_list()
    assert tool.metadata.name == "speak"
    assert list(tool.metadata.get_parameters_dict()["properties"]) == ["text"]
    got = []
    for i, sentence in enumerate(SENTENCES, 1):
        output = tool.call(text=sentence)
        assert not output.is_error
        got.append(line(i, pcm(re.search(r"WAV file: (.+)$", str(output))[1])))
    assert got == EXPECTED


def test_agent_speaks(tmp_path):
    def script(messages, **_):
        """A model that follows a script, so the test needs no key."""
        if messages[-1].role == "tool":
            return ChatMessage(role="assistant", blocks=[TextBlock(text="I said it.")])
        call = ToolCallBlock(
            tool_call_id="1", tool_name="speak", tool_kwargs={"text": SENTENCES[0]}
        )
        return ChatMessage(role="assistant", blocks=[call])

    agent = FunctionAgent(
        tools=KantiToolSpec(folder=tmp_path).to_tool_list(),
        llm=MockFunctionCallingLLM(response_generator=script),
    )

    async def ask():
        return await agent.run("Read this out.")

    answer = asyncio.run(ask())
    assert str(answer) == "I said it."
    (wav,) = tmp_path.glob("*.wav")
    assert line(1, pcm(wav)) == EXPECTED[0]
