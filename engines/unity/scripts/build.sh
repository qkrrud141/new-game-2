#!/usr/bin/env bash
# Batch-mode player build. Default target follows the host OS; override with BUILD_TARGET.
# Official Unity player flags: -buildWindows64Player, -buildOSXUniversalPlayer, -buildLinux64Player.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=unity-common.sh
source "$SCRIPT_DIR/unity-common.sh"

PROJECT_ROOT="$(unity_find_project_root "${PROJECT_PATH:-}")"
EDITOR="$(unity_find_editor "$PROJECT_ROOT")"
OUT_ROOT="${BUILD_DIR:-$PROJECT_ROOT/Builds}"
mkdir -p "$OUT_ROOT"

host="$(uname -s)"
target="${BUILD_TARGET:-}"
if [[ -z "$target" ]]; then
  case "$host" in
    Darwin) target="OSXUniversal" ;;
    Linux) target="Linux64" ;;
    MINGW*|MSYS*|CYGWIN*) target="Windows64" ;;
    *)
      echo "ERROR: Unknown host OS $host. Set BUILD_TARGET=Windows64|OSXUniversal|Linux64|WebGL" >&2
      exit 64
      ;;
  esac
fi

unity_extra=()
if [[ "${UNITY_NOGRAPHICS:-1}" != "0" ]]; then
  unity_extra+=(-nographics)
fi

log="$OUT_ROOT/build-${target}.log"
echo "Building $target..."
echo "  Editor:  $EDITOR"
echo "  Project: $PROJECT_ROOT"
echo "  Log:     $log"

set +e
case "$target" in
  Windows64|StandaloneWindows64)
    "$EDITOR" -batchmode -quit "${unity_extra[@]}" -projectPath "$PROJECT_ROOT" \
      -buildWindows64Player "$OUT_ROOT/Windows64/Game.exe" -logFile "$log"
    ;;
  OSXUniversal|StandaloneOSX)
    "$EDITOR" -batchmode -quit "${unity_extra[@]}" -projectPath "$PROJECT_ROOT" \
      -buildOSXUniversalPlayer "$OUT_ROOT/OSXUniversal/Game.app" -logFile "$log"
    ;;
  Linux64|StandaloneLinux64)
    "$EDITOR" -batchmode -quit "${unity_extra[@]}" -projectPath "$PROJECT_ROOT" \
      -buildLinux64Player "$OUT_ROOT/Linux64/Game" -logFile "$log"
    ;;
  WebGL)
    # No single official one-shot player flag equivalent to the ones above.
    # This uses -buildTarget WebGL; a custom build method may still be required on some projects.
    "$EDITOR" -batchmode -quit "${unity_extra[@]}" -projectPath "$PROJECT_ROOT" \
      -buildTarget WebGL -logFile "$log"
    ;;
  *)
    echo "ERROR: Unsupported BUILD_TARGET='$target' (Windows64|OSXUniversal|Linux64|WebGL)" >&2
    exit 64
    ;;
esac
code=$?
set -e

echo "Unity process exit code: $code"
if [[ -f "$log" ]] && grep -E -q "error CS|Scripts have compiler errors|Build Failed|Build failed" "$log"; then
  echo "ERROR: Build log reports a failure. See $log" >&2
  grep -E "error CS|Scripts have compiler errors|Build Failed|Build failed" "$log" | head -n 40 >&2
  exit 1
fi
if [[ $code -ne 0 ]]; then
  echo "ERROR: Unity exited with $code. See $log" >&2
  exit "$code"
fi
echo "Build finished. Output under $OUT_ROOT"
