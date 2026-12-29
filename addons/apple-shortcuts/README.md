# Kanti Tiny for Apple Shortcuts (macOS)

With this script, Kanti Tiny becomes a Quick Action, a Services menu item or a Share Sheet action in Apple Shortcuts. It speaks the selected text or hands a 24 kHz WAV file to the next step of your shortcut.

## Install

1. Build the command line voice:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
```

2. Open the **Shortcuts** app on macOS, create a shortcut, turn on **Use as Quick Action**, and add a **Run Shell Script** action with **Pass Input: to stdin** that runs `apple-shortcuts/kanti-shortcut.sh` from your clone.

## Example

```sh
echo "Meeting starts in five minutes." | ./apple-shortcuts/kanti-shortcut.sh --wav-path reminder.wav
```

## Build from source

```sh
make -C core/native cli && ./apple-shortcuts/test/proof.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
