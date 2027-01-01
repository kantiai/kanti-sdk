import argparse
import os
from pathlib import Path
import tempfile
from . import DEFAULT_SEED, KantiError, write_wav


def main():
    parser = argparse.ArgumentParser(prog="kanti-tts", description="Save Kanti Tiny speech as a WAV.")
    parser.add_argument("text")
    parser.add_argument("output", type=Path)
    parser.add_argument("--seed", type=lambda s: int(s, 0), default=DEFAULT_SEED)
    parser.add_argument("--speed", type=float, default=1.0, help="0.5 to 2, normally 1")
    args = parser.parse_args()
    part = None
    try:
        with tempfile.NamedTemporaryFile(dir=args.output.parent, delete=False) as temp:
            part = Path(temp.name)
            write_wav(temp, args.text, args.seed, speed=args.speed)
        os.replace(part, args.output)
    except (OSError, ValueError, TypeError, KantiError) as exc:
        parser.error(str(exc))
    finally:
        if part:
            part.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
