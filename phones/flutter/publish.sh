#!/bin/bash
# Puts this package on pub.dev. It needs Dart (brew install dart-sdk). It prints a link for the Google sign-in, then asks y/N.
# The pub job in .github/workflows/stores.yml has checked the package before. publish.sh --dry-run uploads nothing.
set -euo pipefail
cd "$(dirname "$0")"
stage=$(mktemp -d "${TMPDIR:-/tmp}/kanti-pub.XXXXXX")
trap 'rm -rf "$stage"' EXIT
git ls-files -z -- . ':!publish.sh' | tar -cf - --null -T - | tar xf - -C "$stage"
cd "$stage"
python3 - <<'P'
import re
text = open('README.md').read()
new = re.sub(r"1\. In `pubspec\.yaml`:\n\n```yaml\n.*?```", "1. In your project folder:\n\n```sh\nflutter pub add kanti_tts\n```", text, count=1, flags=re.S)
assert new != text, 'the install lines have moved'
open('README.md', 'w').write(new)
P
dart pub publish --skip-validation "$@"
