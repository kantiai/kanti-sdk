# Kanti Voice for Codex

**Start a long task, walk away, and hear "Codex finished. All 212 tests pass."** A small English voice speaks when Codex is done, has a question or needs your permission. It runs on your own computer: no API key, no account and no cloud.

[![Codex finished. All 212 tests pass.](https://raw.githubusercontent.com/kantiai/codex-plugins/main/assets/card.png)](https://kantiai.com/?utm_source=codex&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=codex&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

```sh
codex plugin marketplace add kantiai/codex-plugins
codex plugin add kanti-voice@kantiai
```

Start Codex, type `/hooks`, and trust the two Kanti hooks. Codex asks this for every plugin that brings hooks. From then on it speaks by itself.

You can also ask for it:

- "Run the tests and tell me out loud when they are done."
- "Read me a one-sentence summary of this change."
- "Save this paragraph as intro.wav."

## What is inside

- **Two hooks**, for the end of a turn and for permission requests. They read the first sentence of the answer and speak it.
- **One skill and one [MCP server](https://github.com/kantiai/kanti-tts-mcp)**, for speech on request.

The whole voice is 254 KB. It speaks English, and needs Node.js 18 or later on macOS, Windows or Linux (with `paplay` or `aplay`). Tested with Codex CLI 0.177.3 on macOS.

For Claude Code, use [claude-plugins](https://github.com/kantiai/claude-plugins). Need a voice of your own? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=codex&utm_medium=listing).

## Licence

Apache-2.0. Keep the `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` in `plugins/kanti-voice/scripts` with the voice.
