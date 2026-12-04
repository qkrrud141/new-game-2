# Skill: short playtest / QA pass with MCP

(Unity projects only. For other stacks use the general skills in `skills/INDEX.md`, e.g. `test-driven-development` and `debugging-and-error-recovery`.)

Use this after a playable change, before calling a feature done, or when the user asks to "try the game".

Standalone public "AI playtest agent" repos are still small and were not bundled here. Do this with the Unity MCP already installed (Coplay, IvanMurzak, or later FunplayAI) plus PlayMode tests.

## Steps

1. Confirm the Editor is open and MCP is connected. If not, follow `engines/unity/SETUP.md`.
2. Recompile and read the Console. Stop if there are compile errors.
3. Enter Play Mode with the MCP tools your server actually exposes (names differ by server — use the tool list, do not invent a tool name).
4. Exercise the new behaviour. If the MCP can send input, do the minimum steps (start, move, trigger the feature). If it cannot, write or run a PlayMode test that does the same.
5. Capture a Game view / screen screenshot if the MCP provides that tool. Read it for obvious UI or missing-object issues.
6. Read the Console again for exceptions and errors. Exit Play Mode.
7. Turn any reproducible failure into a PlayMode test under `Assets/Tests/PlayMode` and run `engines/unity/skills/fix-bug-loop.md`.
8. Run `engines/unity/scripts/run-tests.sh` (or MCP `run_tests`) for both modes before saying the playtest passed.

## Done when

Play Mode was actually started (or a PlayMode test covered the path), the Console is clean, screenshots or test results were inspected, and UTF tests are green. If MCP play tools were unavailable, say **unverified** for the interactive portion and rely on PlayMode tests.
