# llama-index-tools-kanti

**Let your LlamaIndex agent read its answer out loud. No API key.** This gives the agent a `speak` tool with an English voice of 254 KB, engine included. The speech is made on your computer.

[![A LlamaIndex agent reads its answer aloud](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/llamaindex/assets/card.png)](https://kantiai.com/?utm_source=llamaindex&utm_medium=listing)

[Type your own sentence and hear it](https://kantiai.com/?utm_source=llamaindex&utm_medium=listing) · [Source](https://github.com/kantiai/kanti-sdk/tree/main/integrations/llamaindex) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Hear it now

```sh
pip install llama-index-tools-kanti
```

```python
from llama_index.tools.kanti import KantiToolSpec

print(KantiToolSpec(play=True).speak("I found three answers in your documents."))
```

It plays the line and prints where the WAV file is. On a server, leave out `play=True`.

## Give it to an agent

```python
from llama_index.core.agent.workflow import FunctionAgent
from llama_index.tools.kanti import KantiToolSpec

agent = FunctionAgent(
    tools=KantiToolSpec(folder="speech").to_tool_list(),
    llm=llm,
    system_prompt="Read your final answer out loud with the speak tool.",
)
await agent.run("What does chapter two say about rain?")
```

The model writes the text and nothing else. You choose the folder, and the model cannot leave it.

## Good to know

- The voice speaks English, at 24 kHz.
- The same text and `seed` always give the same audio.
- Tested with llama-index-core 0.14.26 on Python 3.13.
- Python 3.11 or later, on macOS, Linux (Intel, AMD and Arm) and Windows.

Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=llamaindex&utm_medium=listing).

## Licence

Apache-2.0, for this package and for the voice.
