"""LangChain's own standard tests, then a real agent that calls the tool. No key and no network."""

import wave
from collections.abc import AsyncIterator

from langchain.agents import create_agent
from langchain_core.language_models.fake_chat_models import GenericFakeChatModel
from langchain_core.messages import AIMessage, ToolMessage
from langchain_core.output_parsers import StrOutputParser
from langchain_core.runnables import RunnableGenerator
from langchain_kanti import KantiSpeechTool, speech_stream
from langchain_tests.integration_tests import ToolsIntegrationTests
from langchain_tests.unit_tests import ToolsUnitTests
from reference import EXPECTED, SENTENCES, line


class _Setup:
    @property
    def tool_constructor(self):
        return KantiSpeechTool

    @property
    def tool_constructor_params(self):
        import tempfile

        return {"folder": tempfile.mkdtemp()}

    @property
    def tool_invoke_params_example(self):
        return {"text": "Your report is ready."}


class TestStandardUnit(_Setup, ToolsUnitTests):
    pass


class TestStandardIntegration(_Setup, ToolsIntegrationTests):
    pass


def pcm(path) -> bytes:
    with wave.open(str(path)) as f:
        assert (f.getframerate(), f.getnchannels(), f.getsampwidth()) == (24000, 1, 2)
        return f.readframes(f.getnframes())


class ScriptedModel(GenericFakeChatModel):
    """A model that follows a script, so the test needs no key."""

    def bind_tools(self, tools, **kwargs):
        assert [t.name for t in tools] == ["speak"]
        return self


def test_agent_speaks_the_reference_sentences(tmp_path):
    calls = [
        {"name": "speak", "args": {"text": s}, "id": f"call-{i}", "type": "tool_call"}
        for i, s in enumerate(SENTENCES)
    ]
    model = ScriptedModel(
        messages=iter([AIMessage("", tool_calls=calls), AIMessage("I said all of it.")])
    )
    agent = create_agent(model, tools=[KantiSpeechTool(folder=tmp_path)])
    messages = agent.invoke({"messages": [("user", "Read these out.")]})["messages"]
    results = {m.tool_call_id: m for m in messages if isinstance(m, ToolMessage)}
    assert messages[-1].content == "I said all of it."
    got = [line(i + 1, pcm(results[f"call-{i}"].artifact["path"])) for i in range(len(SENTENCES))]
    assert got == EXPECTED


def test_model_cannot_leave_the_folder(tmp_path):
    tool = KantiSpeechTool(folder=tmp_path)
    assert list(tool.args) == ["text"]
    tool.invoke({"text": "../../hello"})
    assert [p.suffix for p in tmp_path.iterdir()] == [".wav"]


def test_nothing_to_say_is_told_to_the_model(tmp_path):
    message = KantiSpeechTool(folder=tmp_path).invoke(
        {"name": "speak", "args": {"text": "\U0001f44d"}, "id": "x", "type": "tool_call"}
    )
    assert message.status == "error" and "English" in message.content


async def test_speaks_while_the_model_writes():
    wrote_all = False

    async def words(_) -> AsyncIterator[str]:
        nonlocal wrote_all
        for word in " ".join(SENTENCES[:3]).split(" "):
            yield word + " "
        wrote_all = True

    chain = RunnableGenerator(words) | StrOutputParser() | RunnableGenerator(speech_stream)
    heard, early = b"", False
    async for block in chain.astream("go"):
        early = early or not wrote_all
        heard += block
    assert early
    assert len(heard) // 2 == sum(int(e.split()[1]) for e in EXPECTED[:3])


async def test_titles_do_not_end_a_sentence():
    async def words(_):
        yield "Dr. Smith is here. "

    from langchain_kanti.voice import pcm_blocks

    chain = RunnableGenerator(words) | RunnableGenerator(speech_stream)
    heard = b"".join([b async for b in chain.astream("go")])
    assert heard == b"".join([b async for b in pcm_blocks("Dr. Smith is here.")])
