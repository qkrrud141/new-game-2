# Skill: add a feature with tests

(Unity projects only. For other stacks use the general skills in `skills/INDEX.md`, e.g. `test-driven-development` and `debugging-and-error-recovery`.)

Use this when the user asks for new gameplay, UI, or a system change.

## Steps

1. Read `AGENTS.md` and `engines/unity/RULES.md`, `docs/PROJECT.md`, `ProjectSettings/ProjectVersion.txt`, and `Packages/manifest.json`.
2. State the change in one short paragraph (what, where, which files). Do not start a broad refactor.
3. If the feature touches existing prefabs or scripts, run `python3 engines/unity/scripts/index-assets.py` or use Unity MCP to see references.
4. Implement the smallest complete change that compiles. Follow conventions and banned patterns in `AGENTS.md` and `engines/unity/RULES.md`.
5. Add or extend a test under `Assets/Tests/`:
   - Pure logic / data / math → EditMode.
   - Behaviour that needs a frame, a scene, physics, or a GameObject → PlayMode (`[UnityTest]` + `IEnumerator`).
   - If game code lives in an `.asmdef`, add that assembly to the test asmdef `references`.
6. Run the self-verification loop in `engines/unity/VERIFY.md` (EditMode and PlayMode). Fix until green.
7. Report what changed, which tests you ran, and the pass counts. Do not claim done if tests were skipped.

## Done when

Both test modes passed, compile logs are clean, and the new behaviour is covered by at least one test.
