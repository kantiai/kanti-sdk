#!/usr/bin/env python3
import os
import sys
import time
from types import SimpleNamespace

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_jupyter import (
    DEFAULT_SEED,
    SAMPLE_RATE,
    KantiCellNotifier,
    KantiEmptyTextError,
    KantiJupyterEngine,
    format_cell_announcement,
    parse_say_args,
)


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


def main():
    repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    with open(os.path.join(repo_root, "test", "sentences.txt"), "r", encoding="utf-8") as f:
        sentences = [l.rstrip("\r\n") for l in f if l.strip()]
    with open(os.path.join(repo_root, "test", "expected.txt"), "r", encoding="utf-8") as f:
        expected = [l.rstrip("\r\n") for l in f if l.strip()]

    assert len(sentences) == 50 and len(expected) == 50
    engine = KantiJupyterEngine()
    assert engine.sample_rate == SAMPLE_RATE
    assert engine.default_seed == DEFAULT_SEED

    # Empty text check
    try:
        engine.say("   ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    # Test %%say option parser & cell notifier logic
    parsed = parse_say_args("--seed 0x1234 --save clip.wav --no-autoplay Hello notebook")
    assert parsed["seed"] == 0x1234 and parsed["save"] == "clip.wav" and parsed["autoplay"] is False
    assert parsed["text"] == "Hello notebook"
    assert format_cell_announcement(12.2) == "Cell finished in 12 seconds."
    assert format_cell_announcement(3.4, ValueError("bad shape")) == "Cell failed with ValueError after 3 seconds."

    shown = []
    notifier = KantiCellNotifier(engine, min_seconds=0.0, display_fn=shown.append)
    notifier.enabled = True
    notifier.pre_run_cell()
    time.sleep(0.01)
    spoken, wav = notifier.post_run_cell(SimpleNamespace(error_in_exec=None, error_before_exec=None))
    assert "Cell finished" in spoken and wav[:4] == b"RIFF" and len(shown) == 1 and "<audio" in shown[0]

    # Verify all 50 reference sentences
    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = engine.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    print("PASS jupyter: 50 of 50 sentences match, sample for sample")


if __name__ == "__main__":
    main()
