# General rules (engines/general/RULES.md)

Use this for projects with no detected game engine, for engines without their own rules file (Bevy, LÖVE, Defold, Roblox, pygame, ...), and for ordinary software (apps, libraries, backends, scripts).

## Before you write code
1. Read the README, the build/dependency files (`package.json`, `pyproject.toml`, `Cargo.toml`, `*.csproj`, `go.mod`, ...) and the existing tests. Learn the real build and test commands from them, not from guesses.
2. Match the existing style, folder layout and naming. Add dependencies only when needed and tell the user.

## Verify
Run the project's own formatter/linter, type-checker, build and tests. Add a failing test before a bug fix when there is a test runner. If there is none, propose adding the smallest one that fits and ask first. Read the output; report the commands you ran.

## Skills
- 범용 (general software) skills: planning, spec, TDD, debugging, code review, git/PR, security, performance, CI, docs. See the "범용" section of `skills/INDEX.md`; good defaults are `skills/vendor/general/addyosmani-agent-skills/*` and `skills/vendor/general/obra-superpowers/*`.
- Game, but not Unity/Godot/Unreal/web: use `skills/vendor/game-common/` (the gamedev-skills pack also has Bevy, LÖVE, Defold, pygame, Ebitengine and Roblox skills).
