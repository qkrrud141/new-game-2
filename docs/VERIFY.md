# VERIFY.md — how this kit verifies work

The loop is in `AGENTS.md` section 3. The concrete commands per stack live next to the stack's rules:

| Stack | Where |
|---|---|
| Unity | `engines/unity/VERIFY.md` (Test Framework command line, NUnit XML parser, exit-code table) |
| Godot | `engines/godot/RULES.md` → `godot-verify` skill (headless gate; output decides, not exit code) |
| Unreal | `engines/unreal/RULES.md` → `unreal-compile-loop`, `unreal-automation-tests` skills |
| Web / Node | `engines/web/RULES.md` (build, lint, tests, headless browser smoke run) |
| Anything else | `engines/general/RULES.md` (the project's own lint, build, tests) |

Write the real commands for this project into `docs/PROJECT.md` (Build / Test / Run) the first time you find them, so the next session does not have to rediscover them.
