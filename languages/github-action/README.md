# Kanti Tiny GitHub Action (Changelog to Speech)

This action reads the latest section of `CHANGELOG.md` (or text you pass in), turns the markdown into plain sentences, and writes a 24 kHz mono WAV. It builds the 251 KB engine and voice on the runner, so it needs no API key.

## Usage

```yaml
- name: Generate spoken release notes
  uses: kantiai/kanti-sdk/languages/github-action@main
  with:
    changelog_path: CHANGELOG.md
    output_path: release-notes.wav
```

Full workflow example: `example/workflow.yml`.

## Test locally

```sh
make -C languages/c
python3 languages/github-action/test/test_action.py languages/c/build/libkanti.dylib languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
