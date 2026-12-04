# Godot rules (engines/godot/RULES.md)

Load this only when `python3 scripts/detect-engine.py` reports **godot**. General rules in `AGENTS.md` still apply.

## Before you write code
1. Read `project.godot` (`config/features` shows the Godot version, e.g. 4.x) and `docs/PROJECT.md`. Never write Godot 3 names (`KinematicBody`, `yield`, `onready` without `@`, `export` without `@export`) in a 4.x project. If unsure, read `skills/vendor/godot/tipoLi5890-game-studio-godot-dev/skills/godot-version-guard`.
2. Find the Godot binary (`$GODOT_BIN`, or ask the user). Do not guess a path. See `skills/vendor/godot/tipoLi5890-game-studio-godot-dev/skills/godot-cli`.
3. Check which test add-on the project has (GUT or GdUnit4, under `addons/`) or none.
4. Language: GDScript unless the project already uses C# (`*.csproj`).

## Verify (do this after every change, and read the output)
**Godot exits with code 0 even after script parse errors and missing resources. The printed output decides pass or fail, not the exit code.**

- Headless gate: `skills/vendor/godot/tipoLi5890-game-studio-godot-dev/skills/godot-verify` (script `scripts/godot_verify.py` inside that skill: imports, loads every script/shader/scene, runs scenes N frames; prints PASS / FAIL / UNVERIFIED). Copy or call the script from that folder; `UNVERIFIED` is not green.
- Unit tests: `skills/vendor/godot/gamedev-skills-awesome-gamedev-agent-skills/godot-gdscript-headless-testing`, `skills/vendor/godot/tipoLi5890-game-studio-godot-dev/skills/godot-testing`, `skills/vendor/godot/jame581-GodotPrompter/godot-testing`.
- Playing through a moment (input, screenshots): `skills/vendor/godot/tipoLi5890-game-studio-godot-dev/skills/godot-play-harness`.
- Headless runs do not render pixels or audio. Say so when the change is visual or audible.

## Which skills to start with
- Features: see the "Godot" and "기능별" sections of `skills/INDEX.md` (player controller, ability system, inventory, HUD, audio, save/load, state machine, camera, dialogue, AI navigation).
- Editor control (optional): `hi-godot/godot-ai` MCP add-on (see `docs/SETUP_AGENT.md`, "Optional tools").
