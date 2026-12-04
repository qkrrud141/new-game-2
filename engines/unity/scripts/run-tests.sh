#!/usr/bin/env bash
# Run Unity Test Framework EditMode and/or PlayMode tests in batch mode.
# Flags follow Unity Test Framework 1.4.6 command-line docs:
# https://docs.unity3d.com/Packages/com.unity.test-framework@1.4/manual/reference-command-line.html
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=unity-common.sh
source "$SCRIPT_DIR/unity-common.sh"

MODE_FILTER="${1:-All}"
PROJECT_ROOT="$(unity_find_project_root "${PROJECT_PATH:-}")"
EDITOR="$(unity_find_editor "$PROJECT_ROOT")"
OUT_DIR="${TEST_RESULTS_DIR:-$PROJECT_ROOT/TestResults}"
mkdir -p "$OUT_DIR"

unity_extra=()
if [[ "${UNITY_NOGRAPHICS:-1}" != "0" ]]; then
  unity_extra+=(-nographics)
fi

run_mode() {
  local platform="$1"
  local results="$OUT_DIR/${platform}-results.xml"
  local log="$OUT_DIR/${platform}.log"
  # Remove a stale results file so a failed launch cannot be mistaken for a pass.
  rm -f "$results"
  echo "Running $platform tests..."
  echo "  Editor:  $EDITOR"
  echo "  Project: $PROJECT_ROOT"
  echo "  Results: $results"
  echo "  Log:     $log"
  set +e
  "$EDITOR" \
    -runTests \
    -batchmode \
    -quit \
    "${unity_extra[@]}" \
    -projectPath "$PROJECT_ROOT" \
    -testPlatform "$platform" \
    -testResults "$results" \
    -logFile "$log"
  local editor_code=$?
  set -e
  echo "  Unity process exit code: $editor_code (XML is authoritative; Unity does not document a stable test exit code)"
  if [[ ! -f "$results" ]]; then
    echo "ERROR: No test results written for $platform. See $log" >&2
    return 2
  fi
  return 0
}

modes=()
case "$(echo "$MODE_FILTER" | tr '[:upper:]' '[:lower:]')" in
  all|"") modes=(EditMode PlayMode) ;;
  editmode|edit) modes=(EditMode) ;;
  playmode|play) modes=(PlayMode) ;;
  *)
    echo "Usage: $0 [All|EditMode|PlayMode]" >&2
    exit 64
    ;;
esac

failures=0
xmls=()
for mode in "${modes[@]}"; do
  if ! run_mode "$mode"; then
    failures=$((failures + 1))
  fi
  xml="$OUT_DIR/${mode}-results.xml"
  if [[ -f "$xml" ]]; then
    xmls+=("$xml")
  fi
done

if [[ ${#xmls[@]} -eq 0 ]]; then
  echo "ERROR: No test result XML files were produced." >&2
  exit 2
fi

python3 "$SCRIPT_DIR/parse-test-results.py" "${xmls[@]}"
parse_code=$?
if [[ $failures -ne 0 ]]; then
  exit 2
fi
exit "$parse_code"
