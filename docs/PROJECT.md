# PROJECT.md — facts the agent fills in during first setup

- Engine / stack + version: Godot 4.7.2 (stable), `project.godot` (repo root; kit folders carry `.gdignore`)
- Language(s): GDScript
- Packages / dependencies in use: none (no add-ons yet; tests use a plain SceneTree runner)
- Game concept (one line): Gambling roguelike — climb a 40-floor demon king's castle by beating monsters at poker, blackjack, liar's dice and odd-even. Full design: `docs/GDD.md` (Korean).
- Target platform(s): PC (Windows) assumed. TODO confirm with user.
- Source folders: `src/core` (pure rules, no nodes, unit-tested), `src/explore` (2D floor), `src/table` (3D table), `src/autoload` (global state + scene switching), `scenes`, `tests`
- Naming convention: snake_case files and functions, PascalCase `class_name`, Korean only in player-facing strings
- Build command: `godot --headless --path . --import`
- Test command: `godot --headless --path . --script res://tests/test_runner.gd` (exit code 1 on failure)
- Run / smoke-test command: `godot --headless --path . --quit-after 300 > run.log 2>&1; grep -nE "SCRIPT ERROR|^ERROR:" run.log`
- Known quirks: Godot exits 0 even on script errors, so always read the log. Headless runs do not render, so visuals are checked on the user's PC.
