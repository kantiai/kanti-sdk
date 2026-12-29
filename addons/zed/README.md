# Kanti Tiny for Zed

These tasks give Zed a voice through `tasks.json` and `kanti-notify`. The voice runs on your computer.

## Install

1. Build the command line voice and put both programs on your `PATH`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
sudo install core/native/build/kanti-tts shell/kanti-notify /usr/local/bin/
```

2. Copy the task entries from `zed/tasks.json` into `~/.config/zed/tasks.json`, or into `.zed/tasks.json` in your project.
3. Bind a shortcut in `~/.config/zed/keymap.json` to `task::Spawn` with `"task_name": "Kanti: Read Selection Aloud"`.

## Example (`keymap.json`)

```json
[
  {
    "context": "Editor",
    "bindings": { "alt-cmd-k": ["task::Spawn", { "task_name": "Kanti: Read Selection Aloud" }] }
  }
]
```

## Build from source

```sh
make -C core/native cli && ./zed/test/proof.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
