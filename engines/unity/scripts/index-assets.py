#!/usr/bin/env python3
"""Build a lightweight Unity asset GUID index.

Walks Assets/**/*.meta, maps guid -> path, then scans .unity / .prefab / .asset / .mat
YAML for guid references. Writes docs/asset-index.json (or --output).

This is not a full Unity dependency database (it does not expand Addressables,
AssetBundles, or binary-serialized files). Prefer Unity MCP when the Editor is
open. Requires text serialization (Unity's default for version control).
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict
from datetime import datetime, timezone, timedelta
from pathlib import Path

GUID_RE = re.compile(r"\bguid:\s*([0-9a-fA-F]{32})\b")
META_GUID_RE = re.compile(r"(?m)^guid:\s*([0-9a-fA-F]{32})\s*$")
REF_EXTS = {".unity", ".prefab", ".asset", ".mat"}


def find_project_root(start: Path) -> Path:
    for dir_ in [start, *start.resolve().parents]:
        if (dir_ / "Assets").is_dir() and (dir_ / "ProjectSettings").is_dir():
            return dir_
    raise SystemExit(f"ERROR: Could not find a Unity project (Assets/ + ProjectSettings/) from {start}")


def asset_path_for_meta(meta: Path, assets_root: Path) -> str:
    asset = meta.with_suffix("")  # strip .meta
    try:
        return asset.relative_to(assets_root.parent).as_posix()
    except ValueError:
        return asset.as_posix()


def index_project(assets_root: Path) -> dict:
    guid_to_path: dict[str, str] = {}
    path_to_guid: dict[str, str] = {}
    duplicate_guids: dict[str, list[str]] = defaultdict(list)
    missing_meta = []

    for meta in assets_root.rglob("*.meta"):
        if not meta.is_file():
            continue
        text = meta.read_text(encoding="utf-8", errors="replace")
        match = META_GUID_RE.search(text)
        if not match:
            missing_meta.append(str(meta))
            continue
        guid = match.group(1).lower()
        rel = asset_path_for_meta(meta, assets_root)
        if guid in guid_to_path and guid_to_path[guid] != rel:
            if guid not in duplicate_guids:
                duplicate_guids[guid].append(guid_to_path[guid])
            duplicate_guids[guid].append(rel)
        guid_to_path[guid] = rel
        path_to_guid[rel] = guid

    references: dict[str, set[str]] = defaultdict(set)  # guid -> set of referring paths
    unresolved: list[dict] = []

    for path in assets_root.rglob("*"):
        if not path.is_file() or path.suffix.lower() not in REF_EXTS:
            continue
        try:
            rel = path.relative_to(assets_root.parent).as_posix()
        except ValueError:
            rel = path.as_posix()
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        if text.startswith("%YAML") is False and "guid:" not in text[:4000]:
            # Likely binary serialization; skip.
            if "guid:" not in text:
                continue
        for guid in GUID_RE.findall(text):
            g = guid.lower()
            # A file may mention its own guid only in .meta, not usually in the YAML body.
            references[g].add(rel)
            if g not in guid_to_path:
                unresolved.append({"guid": g, "referenced_by": rel})

    # Drop self-references that sometimes appear inside the same file.
    for guid, refs in list(references.items()):
        own = guid_to_path.get(guid)
        if own and own in refs and len(refs) == 1:
            # Keep self-ref only if it is the sole mention; still useful.
            pass

    used_by = {
        guid: {
            "path": guid_to_path.get(guid),
            "referenced_by": sorted(paths),
        }
        for guid, paths in sorted(references.items())
    }

    kst = timezone(timedelta(hours=9))
    generated = datetime.now(kst).strftime("%Y-%m-%d %H:%M KST")

    return {
        "generated_at": generated,
        "assets_root": assets_root.as_posix(),
        "asset_count": len(guid_to_path),
        "guid_to_path": dict(sorted(guid_to_path.items())),
        "path_to_guid": dict(sorted(path_to_guid.items())),
        "duplicate_guids": {k: v for k, v in duplicate_guids.items()},
        "meta_without_guid": missing_meta,
        "references": used_by,
        "unresolved_guids": unresolved,
    }


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Index Unity asset GUIDs and YAML references.")
    parser.add_argument("--project", default=".", help="Unity project root or any folder inside it")
    parser.add_argument("--assets", default="", help="Override Assets/ folder (for tests)")
    parser.add_argument("--output", default="", help="Output JSON path")
    args = parser.parse_args(argv)

    if args.assets:
        assets = Path(args.assets).resolve()
        if not assets.is_dir():
            print(f"ERROR: --assets is not a directory: {assets}", file=sys.stderr)
            return 2
        project = assets.parent
    else:
        project = find_project_root(Path(args.project).resolve())
        assets = project / "Assets"

    data = index_project(assets)
    out = Path(args.output) if args.output else (project / "docs" / "asset-index.json")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Wrote {out}")
    print(f"  assets: {data['asset_count']}")
    print(f"  referenced guids: {len(data['references'])}")
    print(f"  unresolved guids: {len(data['unresolved_guids'])}")
    print(f"  duplicate guids: {len(data['duplicate_guids'])}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
