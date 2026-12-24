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
tar -C "$ROOT" --exclude=./.git --exclude=./dist --exclude=./handoff --exclude=./docs --exclude=./tools --exclude=__pycache__ -cf - . | tar -C "$STAGE/glasstech" -xf -
# Built-in Google sign-in client: kept out of git. Put the "Desktop app" client JSON at
# tools/gcal-client.json (gitignored) or point GLASSTECH_GCAL_CLIENT at it; without it the package
# still works and offers the calendar-link option only.
CLIENT_JSON="${GLASSTECH_GCAL_CLIENT:-$ROOT/tools/gcal-client.json}"
if [ -f "$CLIENT_JSON" ]; then
  python3 -c 'import json,sys; j=json.load(open(sys.argv[1])); c=j.get("installed") or j; assert c["client_id"]' "$CLIENT_JSON" \
    || { echo "tools/gcal-client.json is not an OAuth client JSON" >&2; exit 1; }
  cp "$CLIENT_JSON" "$STAGE/glasstech/bin/gcal-client.default.json"; echo "Including built-in Google client"
else echo "No tools/gcal-client.json: building without Google sign-in (calendar link only)"; fi
cat "$ROOT/tools/run-header.sh" > "$OUT"
tar -C "$STAGE" -czf - glasstech >> "$OUT"
chmod +x "$OUT"
sha256sum "$OUT" | tee "$OUT.sha256"
