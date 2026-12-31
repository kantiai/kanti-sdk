#!/usr/bin/env bash
# Turns a Maven folder into the zip that Maven Central takes: adds javadoc jars, signatures and checksums.
# Use: central.sh maven-folder bundle.zip readme      Needs gpg with a secret key (GPG_PASSPHRASE if it has one).
set -euo pipefail
repo="$(cd "$1" && pwd)"
zip="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
readme="$(cd "$(dirname "$3")" && pwd)/$(basename "$3")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp -R "$repo/." "$work/"
cd "$work"
find . -name 'maven-metadata*' -delete
find . -type f \( -name '*.md5' -o -name '*.sha1' -o -name '*.sha256' -o -name '*.sha512' -o -name '*.asc' \) -delete
cp "$readme" "$work/README.md"
find . -name '*.pom' | while read -r pom; do
  base="${pom%.pom}"
  [[ -e "$base-javadoc.jar" ]] || (cd "$(dirname "$base")" && zip -qj "$(basename "$base")-javadoc.jar" "$work/README.md")
  if [[ ! -e "$base-sources.jar" ]] && ! grep -q '<packaging>pom' "$pom"; then echo "no sources jar for $base" >&2; exit 1; fi
done
rm README.md
find . -type f | while read -r file; do
  gpg --batch --yes --pinentry-mode loopback --passphrase "${GPG_PASSPHRASE:-}" --armor --detach-sign "$file"
  openssl md5 -r "$file" | cut -d' ' -f1 | tr -d '\n' > "$file.md5"
  openssl sha1 -r "$file" | cut -d' ' -f1 | tr -d '\n' > "$file.sha1"
done
rm -f "$zip"
zip -qr "$zip" com
unzip -l "$zip" | tail -1
