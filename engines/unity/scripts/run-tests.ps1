# Run Unity Test Framework EditMode and/or PlayMode tests in batch mode.
# Flags follow Unity Test Framework 1.4.6 command-line docs:
# https://docs.unity3d.com/Packages/com.unity.test-framework@1.4/manual/reference-command-line.html
[CmdletBinding()]
param(
    [ValidateSet("All", "EditMode", "PlayMode")]
    [string]$Mode = "All",
    [string]$ProjectPath = ""
)

$ErrorActionPreference = "Stop"

function Get-UnityProjectRoot([string]$Start) {
    if ([string]::IsNullOrWhiteSpace($Start)) {
        $dir = (Get-Location).Path
    } else {
        $dir = (Resolve-Path $Start).Path
    }
    while ($true) {
        if ((Test-Path (Join-Path $dir "Assets")) -and (Test-Path (Join-Path $dir "ProjectSettings"))) {
            return $dir
        }
        $parent = Split-Path $dir -Parent
        if ([string]::IsNullOrEmpty($parent) -or $parent -eq $dir) {
            throw "Could not find a Unity project (Assets/ + ProjectSettings/) starting from $Start"
        }
        $dir = $parent
    }
}

function Get-UnityEditorVersion([string]$ProjectRoot) {
    $file = Join-Path $ProjectRoot "ProjectSettings/ProjectVersion.txt"
    if (-not (Test-Path $file)) { throw "Missing $file" }
    foreach ($line in Get-Content $file) {
        if ($line -match '^m_EditorVersion:\s*(.+)$') {
            return $Matches[1].Trim()
        }
    }
    throw "Could not parse m_EditorVersion from $file"
}

function Get-UnityEditor([string]$ProjectRoot) {
    if ($env:UNITY_EDITOR -and (Test-Path $env:UNITY_EDITOR)) { return $env:UNITY_EDITOR }
    if ($env:UNITY_PATH -and (Test-Path $env:UNITY_PATH)) { return $env:UNITY_PATH }
    $version = Get-UnityEditorVersion $ProjectRoot
    $candidates = @(
        "C:\Program Files\Unity\Hub\Editor\$version\Editor\Unity.exe",
        "$env:ProgramFiles\Unity\Hub\Editor\$version\Editor\Unity.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    throw "Unity Editor not found for version '$version'. Set UNITY_EDITOR or UNITY_PATH to the Unity executable."
}

$projectRoot = Get-UnityProjectRoot $ProjectPath
$editor = Get-UnityEditor $projectRoot
$outDir = if ($env:TEST_RESULTS_DIR) { $env:TEST_RESULTS_DIR } else { Join-Path $projectRoot "TestResults" }
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$modes = @()
switch ($Mode) {
    "All" { $modes = @("EditMode", "PlayMode") }
    default { $modes = @($Mode) }
}

$xmls = @()
$missing = $false
foreach ($platform in $modes) {
    $results = Join-Path $outDir "$platform-results.xml"
    $log = Join-Path $outDir "$platform.log"
    if (Test-Path $results) { Remove-Item $results -Force }
    Write-Host "Running $platform tests..."
    Write-Host "  Editor:  $editor"
    Write-Host "  Project: $projectRoot"
    Write-Host "  Results: $results"
    Write-Host "  Log:     $log"
    $args = @(
        "-runTests",
        "-batchmode",
        "-quit",
        "-projectPath", $projectRoot,
        "-testPlatform", $platform,
        "-testResults", $results,
        "-logFile", $log
    )
    if ($env:UNITY_NOGRAPHICS -ne "0") {
        $args += "-nographics"
    }
    $proc = Start-Process -FilePath $editor -ArgumentList $args -Wait -PassThru -NoNewWindow
    Write-Host "  Unity process exit code: $($proc.ExitCode) (XML is authoritative; Unity does not document a stable test exit code)"
    if (-not (Test-Path $results)) {
        Write-Error "No test results written for $platform. See $log"
        $missing = $true
    } else {
        $xmls += $results
    }
}

if ($xmls.Count -eq 0) {
    throw "No test result XML files were produced."
}

$parser = Join-Path $PSScriptRoot "parse-test-results.py"
& python $parser @xmls
$parseCode = $LASTEXITCODE
if ($missing) { exit 2 }
exit $parseCode
