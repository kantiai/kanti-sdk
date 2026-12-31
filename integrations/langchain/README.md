# langchain-kanti

**Your agent can talk. Three lines, no API key.** This gives LangChain and LangGraph agents a `speak` tool with an English voice of 254 KB, engine included. The speech is made on your computer.

[![A LangChain agent says: your report is ready](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/langchain/assets/card.png)](https://kantiai.com/?utm_source=langchain&utm_medium=listing)

[Type your own sentence and hear it](https://kantiai.com/?utm_source=langchain&utm_medium=listing) · [Source](https://github.com/kantiai/kanti-sdk/tree/main/integrations/langchain) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Hear it now

```sh
pip install langchain-kanti
```

```python
from langchain_kanti import KantiSpeechTool

print(KantiSpeechTool(play=True).invoke({"text": "Your report is ready."}))
```

It plays the line and prints where the WAV file is. On a server, leave out `play=True`.

## Give it to an agent

```python
from langchain.agents import create_agent
from langchain_kanti import KantiSpeechTool

agent = create_agent("anthropic:claude-sonnet-5-6", tools=[KantiSpeechTool(folder="speech")])
agent.invoke({"messages": [("user", "What is 12 times 12? Tell me out loud.")]})
```

The model writes the text and nothing else. You choose the folder, and the model cannot leave it. The tool message carries `path`, `seconds` and `sample_rate` in its `artifact`.

## Speak while the model writes

`speech_stream` turns streamed text into sound, sentence by sentence, for a voice agent:

```python
from langchain_core.output_parsers import StrOutputParser
from langchain_core.runnables import RunnableGenerator
from langchain_kanti import speech_stream

chain = model | StrOutputParser() | RunnableGenerator(speech_stream)

async for pcm in chain.astream("Tell me a short story."):
    ...  # 24 kHz mono, 16 bit
```

## Good to know

- The voice speaks English.
- The same text and `seed` always give the same audio.
- It passes LangChain's standard tool tests. Tested with langchain 1.7.1 and langchain-core 1.9.8.
- Python 3.11 or later, on macOS, Linux (Intel, AMD and Arm) and Windows.

Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=langchain&utm_medium=listing).

## Licence

Apache-2.0, for this package and for the voice.
