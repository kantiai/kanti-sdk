# Kanti Tiny Hooks for Claude Code, Codex, and Coding Assistants

These hooks speak when Claude Code, Codex CLI, Cursor or another coding assistant finishes a task, asks a question or needs permission. The voice runs on your computer in WebAssembly.

## Install

```sh
npm install -g kanti-tts-hooks
```

For Claude Code, copy the `hooks` entry from [`configs/claude-code-settings.json`](configs/claude-code-settings.json) into `~/.claude/settings.json`. For Codex, copy the line from [`configs/codex-config.toml`](configs/codex-config.toml) into `~/.codex/config.toml`.

## Example

```sh
echo '{"hook_event_name":"Notification","notification_type":"permission_prompt","message":"Run npm test?"}' \
  | kanti-agent-hook --tool Claude
```

## Build from source

```sh
./core/wasm/build.sh && node coding-assistants/test/proof.mjs
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
