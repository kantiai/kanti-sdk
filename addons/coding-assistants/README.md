# Kanti Tiny Hooks for Claude Code, Codex, and Coding Assistants

These hooks speak when Claude Code, Codex CLI, Cursor or another coding assistant finishes a task, asks a question or needs permission. The voice runs on your computer in WebAssembly.

## Install

Install the hook command from a clone, and keep the clone where it is:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
npm install -g ./coding-assistants
```

Then copy the hook entry from `coding-assistants/configs/claude-code-settings.json` into `~/.claude/settings.json`, or from `coding-assistants/configs/codex-config.toml` into `~/.codex/config.toml`.

## Example

```sh
echo '{"hook_event_name":"Notification","notification_type":"permission_prompt","message":"Run npm test?"}' \
  | node coding-assistants/kanti-agent-hook.mjs --tool Claude
```

## Build from source

```sh
./core/wasm/build.sh && node coding-assistants/test/proof.mjs
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
