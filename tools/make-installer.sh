#!/usr/bin/env bash
# Build the self-extracting installer: dist/glasstech-setup-<version>.run
# Usage: bash tools/make-installer.sh   (run from the repository root)
set -eu
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VER=$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$ROOT/setup/wizard.sh")
OUT="$ROOT/dist/glasstech-setup-$VER.run"
STAGE=$(mktemp -d); trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/glasstech" "$ROOT/dist"
# package everything except repo-only files
tar -C "$ROOT" --exclude=./.git --exclude=./dist --exclude=./docs --exclude=./tools -cf - . | tar -C "$STAGE/glasstech" -xf -
cat "$ROOT/tools/run-header.sh" > "$OUT"
tar -C "$STAGE" -czf - glasstech >> "$OUT"
chmod +x "$OUT"
sha256sum "$OUT" | tee "$OUT.sha256"
