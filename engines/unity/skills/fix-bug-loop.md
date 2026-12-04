# Skill: fix a bug until tests are green

(Unity projects only. For other stacks use the general skills in `skills/INDEX.md`, e.g. `test-driven-development` and `debugging-and-error-recovery`.)

Use this when something is broken, a test failed, or the Console shows an exception.

## Steps

1. Reproduce from the report: test name, Console stack, or player steps. Quote the actual error; do not guess.
2. Write a failing test when practical (the bug should fail before your fix, pass after). Skip this only if the bug cannot be expressed in UTF without a large harness — then say so.
3. Make the smallest fix. Do not rename serialized fields or public APIs unless required; if you must rename a serialized field, add `[FormerlySerializedAs]`.
4. Run `engines/unity/scripts/run-tests.sh` / `engines/unity/scripts/run-tests.ps1` or MCP Test Runner for **both** EditMode and PlayMode. Parse XML with `engines/unity/scripts/parse-test-results.py`.
5. Read `TestResults/*.log` (or the Editor Console) for `error CS` and remaining exceptions.
6. Repeat fix → test until green. If a fix causes a new failure, treat that as part of the same loop.
7. Never claim done with skipped tests, missing XML, or remaining compile errors.

## Done when

The new or updated test passes, the original failure is gone, and the full EditMode + PlayMode run is green.
