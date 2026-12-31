"""Sends 50 sentences through the queue of a running ComfyUI and checks the saved files.

    python main.py --cpu --port 8189        # in ComfyUI, with this folder in custom_nodes
    python test/test_comfyui.py http://localhost:8189 PATH_TO_OUTPUT_FOLDER
"""

import json
import sys
import time
import urllib.request
from pathlib import Path

import av
import numpy as np
from reference import EXPECTED, SENTENCES, line

server, output = sys.argv[1], Path(sys.argv[2])


def call(path, body=None):
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(server + path, data, {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=30) as answer:
        return json.load(answer)


graph = {}
for i, text in enumerate(SENTENCES, 1):
    graph[f"say{i}"] = {
        "class_type": "KantiSpeech",
        "inputs": {"text": text, "seed": 0x5EED1234},
    }
    graph[f"save{i}"] = {
        "class_type": "SaveAudio",
        "inputs": {"audio": [f"say{i}", 0], "filename_prefix": f"kanti/{i}"},
    }
started = time.time()
job = call("/prompt", {"prompt": graph})["prompt_id"]
while not (history := call(f"/history/{job}")):
    time.sleep(0.2)
status = history[job]["status"]
assert status["status_str"] == "success", status
for i in range(1, 51):
    (audio,) = history[job]["outputs"][f"save{i}"]["audio"]
    with av.open(output / audio["subfolder"] / audio["filename"]) as f:
        assert f.streams.audio[0].codec_context.sample_rate == 24000
        blocks = [frame.to_ndarray().reshape(-1) for frame in f.decode(audio=0)]
    samples = np.concatenate(blocks)
    if samples.dtype != np.int16:
        samples = np.round(samples / np.iinfo(samples.dtype).max * 32767).astype(np.int16)
    assert line(i, samples.tobytes()) == EXPECTED[i - 1], (i, samples.dtype)
print(f"50/50 reference sentences through ComfyUI in {time.time() - started:.1f} s")
