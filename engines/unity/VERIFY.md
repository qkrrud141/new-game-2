# Local verification

Agents must run this after C# or test changes. See also `AGENTS.md` and `engines/unity/RULES.md`.

## Scripts

From the Unity project root (the folder that contains `Assets/` and `ProjectSettings/`):

```bash
# macOS / Linux
./engines/unity/scripts/run-tests.sh

# Windows (PowerShell)
./engines/unity/scripts/run-tests.ps1

# Optional: one mode only
./engines/unity/scripts/run-tests.sh EditMode
./engines/unity/scripts/run-tests.sh PlayMode

# Summarize NUnit XML (the run-tests scripts already do this)
python3 engines/unity/scripts/parse-test-results.py TestResults/EditMode-results.xml TestResults/PlayMode-results.xml

# Asset GUID index
python3 engines/unity/scripts/index-assets.py

# Player build (optional)
./engines/unity/scripts/build.sh
```

Set `UNITY_EDITOR` or `UNITY_PATH` to the Unity Editor executable if it is not in the default Unity Hub folder for this project's version.

Unity Test Framework command-line flags used by the scripts come from the official manual ([Test Framework 1.4.6, "Running tests from the command line"](https://docs.unity3d.com/Packages/com.unity.test-framework@1.4/manual/reference-command-line.html)):

```
Unity -runTests -batchmode -projectPath PATH_TO_YOUR_PROJECT -testResults results.xml -testPlatform EditMode
Unity -runTests -batchmode -projectPath PATH_TO_YOUR_PROJECT -testResults results.xml -testPlatform PlayMode
```

The same manual says there is no common definition for Unity exit codes, so **always parse the XML**. `parse-test-results.py` exits non-zero if any test failed or a result file is missing.

## Pass / fail

**Green:** both EditMode and PlayMode result files exist, parsed tests have zero failures, and the Editor logs have no `error CS` / compiler errors.

**Not done:** Unity was not found, a mode was skipped, XML is missing, any test failed, or the log still has compile errors.

If MCP can run the Test Runner and read the Console while the Editor is open, that is an acceptable substitute only when you still get a clear pass/fail for **both** modes and you fix until green.
