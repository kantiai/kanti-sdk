"""Compute per-frame lip movement loudness envelope from 24 kHz int16 PCM."""
import math
from .kanti_engine import SAMPLE_RATE


def compute_mouth_envelope(
    pcm,
    fps=24.0,
    sample_rate=SAMPLE_RATE,
    smoothing=0.35,
    noise_floor=0.025,
    gain=2.8,
):
    """Return a list of normalized [0.0, 1.0] mouth-open values, one per video frame."""
    if not pcm or fps <= 0:
        return []
    samples_per_frame = sample_rate / float(fps)
    total_frames = max(1, int(math.ceil(len(pcm) / samples_per_frame)))
    raw_rms = []
    for frame in range(total_frames):
        s0 = int(round(frame * samples_per_frame))
        s1 = min(len(pcm), int(round((frame + 1) * samples_per_frame)))
        if s1 <= s0:
            raw_rms.append(0.0)
            continue
        acc = 0.0
        for i in range(s0, s1):
            v = pcm[i] / 32768.0
            acc += v * v
        rms = math.sqrt(acc / (s1 - s0))
        raw_rms.append(rms)

    peak = max(raw_rms) if raw_rms else 0.0
    scale = (1.0 / max(peak, 1e-4)) if peak > noise_floor else 0.0
    envelope = []
    prev = 0.0
    alpha = max(0.0, min(0.95, float(smoothing)))
    for rms in raw_rms:
        if rms <= noise_floor or scale == 0.0:
            target = 0.0
        else:
            norm = (rms - noise_floor) / max(peak - noise_floor, 1e-4)
            target = min(1.0, max(0.0, (norm ** 0.75) * min(gain, 1.5)))
        smoothed = prev * alpha + target * (1.0 - alpha)
        envelope.append(round(smoothed, 4))
        prev = smoothed
    # Close mouth cleanly on final frame
    if envelope:
        envelope.append(0.0)
    return envelope
