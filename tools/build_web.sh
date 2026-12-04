#!/usr/bin/env bash
# Build the phone/browser version into build/web-publish/.
# Usage: GODOT=/path/to/godot tools/build_web.sh
# Needs the Godot 4.7.2 web export templates installed (Editor > Manage Export Templates).
#
# index.wasm (~40 MB) and index.pck are gzipped and base64-encoded as .txt files so they fit
# hosts that limit file types and sizes; tools/web_shim.html unpacks them in the browser and
# shows a "rotate your phone" hint in portrait.
set -euo pipefail

GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build/web"
PUBLISH="$ROOT/build/web-publish"

rm -rf "$OUT" "$PUBLISH"
mkdir -p "$OUT" "$PUBLISH"
"$GODOT" --headless --path "$ROOT" --export-release "Web" "$OUT/index.html"

cd "$OUT"
cp index.html index.js index.audio.worklet.js index.audio.position.worklet.js \
   index.png index.icon.png index.apple-touch-icon.png "$PUBLISH/"
gzip -9 -c index.wasm | base64 -w 0 > "$PUBLISH/index.wasm.gz.b64.txt"
gzip -9 -c index.pck | base64 -w 0 > "$PUBLISH/index.pck.gz.b64.txt"

python3 - "$PUBLISH/index.html" "$ROOT/tools/web_shim.html" <<'EOF'
import sys
page_path, shim_path = sys.argv[1], sys.argv[2]
page = open(page_path, encoding="utf-8").read()
shim = open(shim_path, encoding="utf-8").read()
page = page.replace('<html lang="en">', '<html lang="ko">', 1)
page = page.replace('"ensureCrossOriginIsolationHeaders":true', '"ensureCrossOriginIsolationHeaders":false', 1)
marker = '<script src="index.js"></script>'
if marker not in page:
    sys.exit("index.js script tag not found in exported page")
page = page.replace(marker, shim + "\t\t" + marker, 1)
open(page_path, "w", encoding="utf-8").write(page)
EOF

ls -la "$PUBLISH"
