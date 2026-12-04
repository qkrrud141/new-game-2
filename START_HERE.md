# START HERE (agent bootstrap)

Any coding agent opening this project reads this automatically through `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/000-bootstrap.mdc`, `GEMINI.md`, or `.github/copilot-instructions.md`. Do not wait for the user to tell you to start.

## Every session, before anything else
1. Check whether `.ai/setup-done` exists.
2. If it does NOT exist, run first-time setup now, before the user's request:
   1. Run `python3 scripts/detect-engine.py` and note the engine(s) and version(s).
   2. Read `docs/SETUP_AGENT.md` and the engine setup it points to (for Unity: `engines/unity/SETUP.md`). Execute it top to bottom. Use only the documented commands.
   3. Fill `docs/PROJECT.md` from what you can detect (engine + version, packages/dependencies, test command, run command, folder layout, naming/namespace conventions). Leave a clear TODO for anything only the user knows (game concept, target platform, art style).
   4. If it is a Unity project, also run `python3 engines/unity/scripts/index-assets.py` to build `docs/asset-index.json`.
   5. Run the engine's verify loop once (see `engines/<engine>/RULES.md`) and confirm it is green, or record exactly why it cannot run yet.
   6. Write `.ai/setup-done` with the date, detected engine(s)/version(s), what was installed, and the verify result. Commit it if the project uses git.
   7. Tell the user in 2-3 short Korean sentences what you set up and anything they must do by hand (e.g. engine license, opening the editor once). Then continue with the user's original request.
3. If it exists, skim `.ai/setup-done` and `docs/PROJECT.md`, re-run `python3 scripts/detect-engine.py` (the stack may have changed), then start the user's request.

If no engine is detected and the folder is empty, ask the user (one short Korean question) which engine or stack they want, then follow `docs/SETUP_AGENT.md` section "New project".

## Always
- Follow `AGENTS.md` and the matching `engines/<engine>/RULES.md`. Never report a task done until build + tests are green and you have read the output.
- Before starting a task, read `skills/INDEX.md` and open the matching skill(s) (at most three). Local kit skills are in `skills/*.md`; vendored public skills are under `skills/vendor/<group>/`.
- Reply to the user in Korean.
