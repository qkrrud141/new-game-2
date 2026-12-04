#!/usr/bin/env bash
# Shared helpers for locating a Unity project and Editor. Sourced by other scripts.
set -euo pipefail

unity_find_project_root() {
  local start="${1:-}"
  if [[ -n "$start" ]]; then
    start="$(cd "$start" && pwd)"
  else
    start="$(pwd)"
  fi
  local dir="$start"
  while true; do
    if [[ -d "$dir/Assets" && -d "$dir/ProjectSettings" ]]; then
      echo "$dir"
      return 0
    fi
    local parent
    parent="$(dirname "$dir")"
    if [[ "$parent" == "$dir" ]]; then
      break
    fi
    dir="$parent"
  done
  echo "ERROR: Could not find a Unity project (Assets/ + ProjectSettings/) starting from $start" >&2
  return 1
}

unity_read_editor_version() {
  local project="$1"
  local file="$project/ProjectSettings/ProjectVersion.txt"
  if [[ ! -f "$file" ]]; then
    echo "ERROR: Missing $file" >&2
    return 1
  fi
  # m_EditorVersion: 2022.3.50f1
  sed -n 's/^m_EditorVersion:[[:space:]]*//p' "$file" | head -n 1 | tr -d '\r'
}

unity_find_editor() {
  local project="$1"
  if [[ -n "${UNITY_EDITOR:-}" && -x "${UNITY_EDITOR}" ]]; then
    echo "$UNITY_EDITOR"
    return 0
  fi
  if [[ -n "${UNITY_PATH:-}" && -x "${UNITY_PATH}" ]]; then
    echo "$UNITY_PATH"
    return 0
  fi
  local version
  version="$(unity_read_editor_version "$project" || true)"
  local candidates=()
  case "$(uname -s)" in
    Darwin)
      if [[ -n "$version" ]]; then
        candidates+=("/Applications/Unity/Hub/Editor/$version/Unity.app/Contents/MacOS/Unity")
      fi
      ;;
    Linux)
      if [[ -n "$version" ]]; then
        candidates+=("$HOME/Unity/Hub/Editor/$version/Editor/Unity")
        candidates+=("/opt/unity/Editor/Unity")
      fi
      ;;
    MINGW*|MSYS*|CYGWIN*)
      if [[ -n "$version" ]]; then
        candidates+=("/c/Program Files/Unity/Hub/Editor/$version/Editor/Unity.exe")
      fi
      ;;
  esac
  local c
  for c in "${candidates[@]}"; do
    if [[ -x "$c" ]]; then
      echo "$c"
      return 0
    fi
  done
  echo "ERROR: Unity Editor not found for version '${version:-unknown}'." >&2
  echo "Set UNITY_EDITOR or UNITY_PATH to the Unity executable and retry." >&2
  return 1
}
