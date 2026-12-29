#!/usr/bin/env python3
"""Protocol and 50-sentence sample-for-sample test for Speech Dispatcher sd_kanti."""
import os
import subprocess
import sys
import tempfile


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def read_until(proc, prefix):
    lines = []
    while True:
        line = proc.stdout.readline()
        if not line:
            raise RuntimeError(f"EOF waiting for {prefix!r}; got {lines}")
        line = line.rstrip("\r\n")
        lines.append(line)
        if line.startswith(prefix):
            return lines


def send(proc, text):
    proc.stdin.write(text)
    proc.stdin.flush()


def main():
    binary = sys.argv[1]
    sent_path = sys.argv[2]
    exp_path = sys.argv[3]

    with open(sent_path, "r", encoding="utf-8") as fs, open(exp_path, "r", encoding="utf-8") as fe:
        sentences = [l.rstrip("\r\n") for l in fs]
        expected = [tuple(map(int, l.split())) for l in fe]
    assert len(sentences) == 50 and len(expected) == 50

    scratch = os.path.dirname(os.path.abspath(binary))
    pcm_file = os.path.join(scratch, ".sd_test_pcm.raw")
    if os.path.exists(pcm_file):
        os.unlink(pcm_file)

    env = os.environ.copy()
    env["KANTI_SD_PCM_OUT"] = pcm_file

    conf_path = os.path.join(scratch, "kanti.conf")
    cmd = [binary, conf_path] if os.path.exists(conf_path) else [binary]
    proc = subprocess.Popen(
        cmd,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        env=env,
    )
    try:
        # 1) INIT
        send(proc, "INIT\n")
        lines = read_until(proc, "200 OK INIT")
        assert any("Kanti Tiny" in l for l in lines)

        # 2) LIST VOICES
        send(proc, "LIST VOICES\n")
        lines = read_until(proc, "200 OK VOICE LIST SENT")
        assert any("kanti-tiny\ten\tnone" in l for l in lines)

        # 3) SET & AUDIO
        send(proc, "SET\nrate=0\nvolume=100\n.\n")
        read_until(proc, "203 OK SETTINGS RECEIVED")
        send(proc, "AUDIO\naudio_output_method=auto\n.\n")
        read_until(proc, "203 OK AUDIO INITIALIZED")

        # 4) All 50 sentences via SPEAK (with SSML wrapper on even lines to verify SSML stripping)
        for i, (text, (idx, exp_n, exp_h)) in enumerate(zip(sentences, expected)):
            if os.path.exists(pcm_file):
                os.unlink(pcm_file)
            payload = f"<speak>{text}</speak>" if (i % 5 == 0 and "&" not in text and "<" not in text) else text
            # SSIP dot-escaping if line starts with '.'
            if payload.startswith("."):
                payload = "." + payload
            send(proc, f"SPEAK\n{payload}\n.\n")
            read_until(proc, "200 OK RECEIVING DATA")
            read_until(proc, "701 BEGIN")
            read_until(proc, "702 END")

            with open(pcm_file, "rb") as f:
                pcm = f.read()
            assert len(pcm) == exp_n * 2 and fnv1a(pcm) == exp_h, (
                f"sd_kanti mismatch line {idx}: got ({len(pcm)//2}, {fnv1a(pcm)}) expected ({exp_n}, {exp_h})"
            )

        # 5) SSML <mark name="..."/> index mark test (Orca / Emacspeak say-all tracking)
        if os.path.exists(pcm_file):
            os.unlink(pcm_file)
        send(proc, 'SPEAK\n<speak>Hello <mark name="mid1"/> world.</speak>\n.\n')
        read_until(proc, "200 OK RECEIVING DATA")
        read_until(proc, "701 BEGIN")
        mark_lines = read_until(proc, "700 INDEX MARK")
        assert "700-mid1" in mark_lines, f"missing index mark in {mark_lines}"
        read_until(proc, "702 END")
        assert os.path.getsize(pcm_file) > 0, "SSML mark utterance produced no audio"

        # 6) KEY command underscore expansion + non-default rate/volume scaling
        if os.path.exists(pcm_file):
            os.unlink(pcm_file)
        send(proc, "SET\nrate=50\nvolume=50\n.\n")
        read_until(proc, "203 OK SETTINGS RECEIVED")
        send(proc, "KEY\nshift_a\n.\n")
        read_until(proc, "200 OK RECEIVING DATA")
        read_until(proc, "701 BEGIN")
        read_until(proc, "702 END")
        assert os.path.getsize(pcm_file) > 0, "KEY utterance produced no audio"
        send(proc, "SET\nrate=0\nvolume=100\n.\n")
        read_until(proc, "203 OK SETTINGS RECEIVED")

        # 7) STOP preemption test on a long sentence
        if os.path.exists(pcm_file):
            os.unlink(pcm_file)
        long_text = " ".join(sentences[:6])
        send(proc, f"SPEAK\n{long_text}\n.\n")
        read_until(proc, "200 OK RECEIVING DATA")
        read_until(proc, "701 BEGIN")
        send(proc, "STOP\n")
        end_line = proc.stdout.readline().rstrip("\r\n")
        assert end_line in ("703 STOP", "702 END"), f"unexpected line after STOP: {end_line!r}"

        # 8) QUIT
        send(proc, "QUIT\n")
        read_until(proc, "210 OK QUIT")
        rc = proc.wait(timeout=5)
        assert rc == 0, f"sd_kanti exited {rc}"
        print("sd_kanti: 50 of 50 sentences match sample for sample (SSIP + SSML marks + KEY + rate/volume + STOP)")
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()
        if os.path.exists(pcm_file):
            os.unlink(pcm_file)


if __name__ == "__main__":
    main()
