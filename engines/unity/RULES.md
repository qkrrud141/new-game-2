# Unity rules (engines/unity/RULES.md)

> Load this file only when `python3 scripts/detect-engine.py` reports **unity** (or the user is working in a Unity project). Session bootstrap lives in [../../START_HERE.md](../../START_HERE.md); general rules are in [../../AGENTS.md](../../AGENTS.md).

These are the extra rules for any coding agent working in a Unity project. They add to the general rules in `AGENTS.md`.

Parts of the C# guardrails are adapted from [scoyoc5/unity-ai-agent-rules](https://github.com/scoyoc5/unity-ai-agent-rules) (MIT, Copyright (c) 2026 John V). See `docs/licenses/scoyoc5-LICENSE.txt`. This kit adds architecture bans and a mandatory self-verification loop.

## Skills

Before you start a task, open [`skills/INDEX.md`](../../skills/INDEX.md). Pick the matching skill(s) and follow them — local kit files under `skills/`, or vendored `SKILL.md` folders under `skills/vendor/`. If several apply, load at most two or three. If a vendored skill conflicts with the self-verification loop below, this file wins.

Official Unity skills ([Unity-Technologies/skills](https://github.com/Unity-Technologies/skills)) are **not** copied into this repo (Unity Companion License). Install them at setup time using `engines/unity/SETUP.md`.

## Before you write any code


1. Read `ProjectSettings/ProjectVersion.txt` (`m_EditorVersion`). Never emit APIs newer than that Unity version.
2. Read `Packages/manifest.json`. Use only packages that are already installed. If a package is missing, say so; do not assume Input System, Cinemachine, Addressables, Netcode, URP, or TextMeshPro are present.
3. Read `docs/PROJECT.md` if it exists and follow it over your defaults.
4. Check `.asmdef` files. Code that lives in an assembly must reference every assembly it uses.
5. If you need to know which assets reference a script, material, or prefab, run `python3 engines/unity/scripts/index-assets.py` and read `docs/asset-index.json`, or query the Unity MCP if the Editor is open.

## Unity C# conventions

- Write complete, compilable files: every required `using`, the namespace, and matching braces. Do not leave `// ...rest unchanged` stubs unless the user asked for a diff.
- The file name must match the `MonoBehaviour` / `ScriptableObject` class name.
- Keep the file's existing namespace. New gameplay files follow `docs/PROJECT.md` (for example `MyGame.Player`).
- Prefer `[SerializeField] private` fields over public fields for Inspector data.
- Subscribe to events in `OnEnable` and unsubscribe in `OnDisable` (not `Start` / `OnDestroy` only).
- Unity null checks on `UnityEngine.Object`: use `== null` / `!= null`. Never use `?.` or `??` on Unity objects; they miss Unity's "fake null" after `Destroy`.
- Never remove a `using` directive unless you have checked that nothing in the file uses it. If unsure, keep it.
- When you add types, add the matching usings (`System.Collections` for coroutines, `System.Collections.Generic` for List/Dictionary, `UnityEngine.SceneManagement`, `UnityEngine.UI`, `TMPro`, `UnityEngine.InputSystem`, `UnityEngine.Serialization` for `[FormerlySerializedAs]`, `UnityEditor` only in Editor assemblies or `#if UNITY_EDITOR`).
- Watch name clashes: `UnityEngine.Random` vs `System.Random`, `UnityEngine.Object` vs `System.Object`.
- Version-correct APIs (read `ProjectVersion.txt` first):

| Topic | 2022.3 LTS | Unity 6 (6000.x) |
| --- | --- | --- |
| Rigidbody velocity | `rb.velocity` | `rb.linearVelocity` (`velocity` is obsolete) |
| Rigidbody drag | `rb.drag`, `rb.angularDrag` | `rb.linearDamping`, `rb.angularDamping` |
| Rigidbody2D velocity | `rb2d.velocity` | `rb2d.linearVelocity` |
| Find objects | `FindFirstObjectByType<T>()` / `FindObjectsByType<T>(FindObjectsSortMode.None)` | same (`FindObjectOfType` is obsolete) |
| Async | Coroutines | Coroutines or `Awaitable` |

## Architecture and banned patterns

- Change only what the task needs. Do not rename or delete public members, serialized fields, or assets without saying so first. Renaming a serialized field resets Inspector and prefab values unless you add `[FormerlySerializedAs("oldName")]`.
- Do not invent Unity APIs. If you are not sure an API exists in this Unity version, write **unverified** and link https://docs.unity3d.com/ScriptReference/. Do not guess.
- Common hallucinations to avoid: `GameObject.FindByTag` (real: `FindWithTag` / `FindGameObjectsWithTag`), `transform.GetChildByName` (real: `transform.Find`), `Input.GetAction`, `Rigidbody.AddVelocity`, `Vector3.Clamp`, `Destroy(obj, immediate: true)`.
- Do not use `FindObjectOfType`, `FindObjectsOfType`, `GameObject.Find`, or `FindWithTag` in `Update` / `FixedUpdate` / `LateUpdate`. Cache references.
- Do not use the legacy `Input` class (`Input.GetAxis`, `Input.GetKey`) if `com.unity.inputsystem` is in the manifest and Active Input Handling is the new system.
- Do not use the obsolete `WWW` class or `GUIText`. Do not use `OnGUI` for game UI (debug overlays only).
- Do not edit `Library/`, `Temp/`, `obj/`, `Logs/`, or invent/change `.meta` GUIDs. Do not hand-edit scene/prefab YAML unless a Unity MCP tool did it, or the user asked you to.
- Do not add `#pragma warning disable` to hide compile errors.
- Do not introduce singletons that perform work in `Awake` across scenes unless `docs/PROJECT.md` already uses that pattern.
- Keep per-frame allocations low: no LINQ and no `GetComponent` in hot loops.

## Mandatory self-verification loop

You must verify your own work. Do **not** ask the user to read the code or "check if it compiles" as a substitute for this loop. Do **not** claim the task is done until the loop is green.

After every C# or test change:

1. **Compile / Console**
   - If the Unity Editor is open and MCP or Unity CLI can recompile and read the Console, do that (`unity recompile` then `unity logs --console` when Unity CLI is available; otherwise the project's MCP test/console tools).
   - If the Editor is not open, run the local scripts in `engines/unity/VERIFY.md` (`engines/unity/scripts/run-tests.sh` or `engines/unity/scripts/run-tests.ps1`). Those scripts compile the project as part of `-runTests`.
2. **Tests** — Run EditMode and PlayMode tests. Prefer `engines/unity/scripts/run-tests.sh` (macOS/Linux) or `engines/unity/scripts/run-tests.ps1` (Windows). If MCP can run the Unity Test Runner, you may use it, but still confirm both modes and a parsed result summary.
3. **Read failures** — Run `python3 engines/unity/scripts/parse-test-results.py TestResults/*.xml`. Read the Editor log (`TestResults/*.log`) for compile errors (`error CS`, `Compiler Error`).
4. **Fix and repeat** — Fix compile errors first, then failing tests, then console errors/exceptions. Loop until both test modes pass and the log has no compile errors.
5. **Never claim "done"** if tests were skipped, Unity was not found, XML results are missing, or any test failed. Report what you ran, the counts, and anything **unverified**.

New gameplay behavior needs an EditMode or PlayMode test (see `engines/unity/skills/add-feature-with-tests.md` and any matching entries in `skills/INDEX.md`). A bug fix should include a failing test when practical (`engines/unity/skills/fix-bug-loop.md`, plus `systematic-debugging` / `test-driven-development` when they apply).

## Setup

If MCP, official Unity skills, or the Test Framework are missing, follow `engines/unity/SETUP.md` and install them. Do not invent package Git URLs; use only the commands in that file.
