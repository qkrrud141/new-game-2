#!/usr/bin/env python3
"""Detect which game engine(s) / stack a project uses so the agent can load the right rules.

Usage:
  python3 scripts/detect-engine.py            # human/agent readable lines
  python3 scripts/detect-engine.py --json     # JSON
  python3 scripts/detect-engine.py --root DIR # scan DIR (default: current dir)

Looks in the root and up to 2 folder levels below it (monorepos, "MyGameUnity/" subfolders).
Never writes files. Engines reported: unity, godot, unreal, web-game, web, node, roblox,
bevy, love2d, defold, python, dotnet, general (nothing recognised).
"""
import argparse, json, os, sys
from pathlib import Path

SKIP = {".git", "node_modules", "Library", "Temp", "Obj", "obj", "Binaries", "Intermediate", "Saved",
        "DerivedDataCache", ".godot", "dist", "build", "target", "__pycache__", ".venv", "venv", "skills", "engines"}
WEB_GAME_DEPS = ("phaser", "three", "pixi.js", "pixijs", "@pixi/", "babylonjs", "@babylonjs/", "playcanvas",
                 "excalibur", "melonjs", "kaboom", "kaplay", "@react-three/fiber", "matter-js", "p5", "cocos")

def candidates(root: Path, depth: int = 2):
    yield root
    if depth <= 0:
        return
    try:
        children = sorted(p for p in root.iterdir() if p.is_dir() and p.name not in SKIP and not p.name.startswith("."))
    except OSError:
        return
    for c in children:
        yield from candidates(c, depth - 1)

def detect_dir(d: Path):
    found = []
    def has(name): return (d / name).exists()
    try:
        names = os.listdir(d)
    except OSError:
        return found
    if has("ProjectSettings/ProjectVersion.txt") and has("Assets"):
        ver = ""
        try:
            for line in (d / "ProjectSettings/ProjectVersion.txt").read_text(errors="replace").splitlines():
                if line.startswith("m_EditorVersion:"):
                    ver = line.split(":", 1)[1].strip()
        except OSError:
            pass
        found.append(("unity", ver))
    if has("project.godot"):
        ver = ""
        try:
            for line in (d / "project.godot").read_text(errors="replace").splitlines():
                if line.startswith("config/features="):
                    ver = line.split("=", 1)[1].strip()
                    break
        except OSError:
            pass
        found.append(("godot", ver))
    if any(n.endswith(".uproject") for n in names):
        up = [n for n in names if n.endswith(".uproject")][0]
        ver = ""
        try:
            ver = json.loads((d / up).read_text(errors="replace")).get("EngineAssociation", "")
        except Exception:
            pass
        found.append(("unreal", ver))
    if has("package.json"):
        try:
            pkg = json.loads((d / "package.json").read_text(errors="replace"))
        except Exception:
            pkg = {}
        deps = {**pkg.get("dependencies", {}), **pkg.get("devDependencies", {})}
        hit = sorted(k for k in deps if any(k == w or k.startswith(w) for w in WEB_GAME_DEPS))
        if hit:
            found.append(("web-game", ",".join(hit)))
        else:
            found.append(("node", ",".join(sorted(deps))[:80]))
    if has("default.project.json") or any(n.endswith(".rbxlx") for n in names):
        found.append(("roblox", ""))
    if has("Cargo.toml"):
        try:
            if "bevy" in (d / "Cargo.toml").read_text(errors="replace"):
                found.append(("bevy", ""))
        except OSError:
            pass
    if has("conf.lua") and has("main.lua"):
        found.append(("love2d", ""))
    if has("game.project"):
        found.append(("defold", ""))
    if has("pyproject.toml") or has("requirements.txt"):
        found.append(("python", ""))
    if any(n.endswith((".sln", ".csproj")) for n in names) and not has("Assets"):
        found.append(("dotnet", ""))
    return found

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    root = Path(a.root).resolve()
    results = []
    for d in candidates(root):
        for eng, info in detect_dir(d):
            results.append({"engine": eng, "path": str(d.relative_to(root)) or ".", "info": info})
    engines = sorted({r["engine"] for r in results}) or ["general"]
    if a.json:
        print(json.dumps({"engines": engines, "matches": results}, ensure_ascii=False, indent=2))
    else:
        print("engines:", " ".join(engines))
        for r in results:
            print(f"- {r['engine']}\t{r['path']}\t{r['info']}")
        if not results:
            print("- general\t.\t(no game engine files found; use general rules and skills)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
