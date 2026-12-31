# Xcode, out loud

You press Command-U and look away. A minute later your Mac says: "Coffee App failed its tests."

![Xcode after a failed test run, and what the voice says](preview.png)

A small English voice for Xcode behaviors. 254 KB, on your Mac, with no account and no network request when it speaks.

**[Hear it first](https://kantiai.com/?utm_source=xcode&utm_medium=listing)**: type a sentence and listen in your browser.

## Install

Quit Xcode, then paste this into Terminal:

```sh
git clone --depth 1 https://github.com/kantiai/kanti-tts-xcode ~/.kanti-xcode
sh ~/.kanti-xcode/install.sh
```

It speaks when a build fails and when tests pass or fail. `install.sh --all` also speaks for every build that works. `install.sh --remove` takes it out again. Behaviors that you made yourself stay as they are.

By hand: **Xcode > Settings > Behaviors**, pick an event, tick **Run** and choose the file with the same name in `~/.kanti-xcode/events`.

## Your own words

The four files in `events` are one line each. This one speaks when a build fails:

```sh
exec "$(dirname "$0")/speak.sh" "does not build."
```

From a build phase or any script: `~/.kanti-xcode/say "Your coffee is ready."`

Apple silicon and Intel. English only.

## Tested

[Every change runs in the real Xcode](.github/workflows/test.yml): it builds and tests a small app, and the four behaviors speak.

## Licence

Apache-2.0. The voice comes from the [Kanti SDK](https://github.com/kantiai/kanti-sdk), with `NOTICE` and `CMUDICT-LICENSE`.
