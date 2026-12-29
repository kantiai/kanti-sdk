# Kanti Tiny MCP Server

This Model Context Protocol server runs over stdio and lets an AI assistant speak aloud on your computer or write a 24 kHz mono WAV. It uses `libkanti` and only the Python standard library.

## Install

```sh
git clone https://github.com/kantiai/kanti-sdk
make -C kanti-sdk/languages/c
```

Then add the server to your MCP client config with the full path of your clone. The same file is in `example/claude_desktop_config.json`. On Linux the library is `libkanti.so`.

```json
{
  "mcpServers": {
    "kanti-tts": {
      "command": "python3",
      "args": ["/path/to/kanti-sdk/languages/mcp-server/kanti_mcp.py"],
      "env": { "KANTI_LIB": "/path/to/kanti-sdk/languages/c/build/libkanti.dylib" }
    }
  }
}
```

## Tools

- `speak(text, seed?, dry_run?)`: synthesizes speech and plays it through the local audio player (`afplay`, `paplay`, or `aplay`).
- `synthesize_wav(text, output_path?, seed?)`: writes a 24 kHz mono WAV file or returns base64 WAV bytes.
- `voice_info()`: returns voice name, sample rate (`24000`), version, and default seed.

## Test

```sh
python3 languages/mcp-server/test/test_mcp.py languages/mcp-server/kanti_mcp.py languages/c/build/libkanti.dylib languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
