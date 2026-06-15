param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [ValidateSet("auto", "java-gradle", "python", "node", "web", "dotnet", "go", "rust", "generic")]
    [string]$Profile = "auto",

    [string]$LmStudioBaseUrl = "http://127.0.0.1:1234/v1",

    [string]$Model = "qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k",

    [switch]$InstallPythonTestTools
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$TemplateDir = Join-Path $Root "opencode-profiles\secure-executor"
$TemplatePath = Join-Path $TemplateDir "opencode.template.json"
$GradleHelperPath = Join-Path $TemplateDir "run-gradle.ps1"

if (-not (Test-Path $TemplatePath)) {
    throw "OpenCode template not found: $TemplatePath"
}

$SafeProject = $Project -replace '[^A-Za-z0-9_.-]', '-'
$SafeProject = $SafeProject.Trim(".-_")
if (-not $SafeProject) {
    $SafeProject = "default"
}

$Workspace = Join-Path $WorkspaceRoot $SafeProject
New-Item -ItemType Directory -Force -Path $Workspace | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Workspace "prompts") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Workspace "reports") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Workspace "reports\checkpoints") | Out-Null

$Config = Get-Content -Raw -Path $TemplatePath
$Config = $Config.Replace("__LM_STUDIO_BASE_URL__", $LmStudioBaseUrl)
$Config = $Config.Replace("__LM_STUDIO_MODEL__", $Model)
Set-Content -Path (Join-Path $Workspace "opencode.json") -Value $Config -Encoding utf8

Copy-Item -Path $GradleHelperPath -Destination (Join-Path $Workspace "run-gradle.ps1") -Force

$ProfileGuidance = switch ($Profile) {
    "auto" {
        "OpenClaw or Codex should choose the best stack for the task, then write a focused prompt pack before implementation."
    }
    "java-gradle" {
        "Prefer Java 21, Spring Boot when appropriate, Gradle wrapper first, and the Controller -> Service -> SubService -> DependencyClient structure."
    }
    "python" {
        "Prefer a workspace-local .venv, pytest, importable modules, and README commands for direct run and tests."
    }
    "node" {
        "Prefer npm/pnpm/yarn scripts for test/build/lint. Do not install packages unless the user explicitly approves."
    }
    "web" {
        "Choose a web stack based on requirements. Prefer test/build scripts and README commands for local dev and production build."
    }
    "dotnet" {
        "Prefer dotnet build and dotnet test. Keep projects and test projects separated."
    }
    "go" {
        "Prefer go test ./... and go build ./.... Keep packages small and explicit."
    }
    "rust" {
        "Prefer cargo test, cargo build, and cargo clippy when available."
    }
    default {
        "Keep the stack small, explicit, and testable. Document exact run and test commands."
    }
}

$SupportedStacks = @"
## Supported Stack Profiles
- auto: Codex/OpenClaw chooses the best stack for the task.
- java-gradle: Java/Spring Boot with Gradle preferred.
- python: Python CLI/library/app with pytest.
- node: Node.js service/tooling.
- web: Website or frontend app.
- dotnet: .NET application or service.
- go: Go service/CLI/batch process.
- rust: Rust CLI/service/library.
- generic: fallback for other stacks.
"@

$Readme = @"
# $SafeProject

This is a D-drive OpenCode workspace.

## Profile
- Profile: $Profile
- LM Studio base URL: $LmStudioBaseUrl
- Model: $Model

## Profile Guidance
$ProfileGuidance

$SupportedStacks

## Durable Project Memory
This workspace treats files as the source of truth. OpenClaw or WhatsApp chat
history may be reset at any time, so agents must use these files for continuity:

- CURRENT_STATE.md: current goal, status, known issues, and verification state.
- DECISIONS.md: durable architecture and product decisions.
- TASKS.md: ready, in-progress, done, and blocked tasks.
- CHECKPOINTS.md: index of checkpoint summaries.
- reports/checkpoints/: timestamped checkpoint details.

Before every implementation task, read README.md, CURRENT_STATE.md,
DECISIONS.md, and TASKS.md. After every implementation task, update
CURRENT_STATE.md and TASKS.md. Add important decisions to DECISIONS.md and add
checkpoint notes when a task is verified.

## Safe Launch
Run OpenCode from the repository root with:

~~~powershell
.\run-opencode.ps1 -Project "$SafeProject" -Message "your task here"
~~~

## Common Verification Commands
Use the command that matches the chosen stack:

- Java/Gradle wrapper: .\gradlew.bat test
- Java/Gradle Docker fallback: .\run-gradle.ps1 test
- Python: .\.venv\Scripts\python.exe -m pytest -q
- Node: npm test and npm run build
- .NET: dotnet test
- Go: go test ./...
- Rust: cargo test

## Java / Gradle
Prefer the project Gradle wrapper when it exists:

~~~powershell
.\gradlew.bat test
~~~

If no wrapper exists, use the Dockerized Gradle helper:

~~~powershell
.\run-gradle.ps1 test
~~~

## Rules
- Keep all generated files inside this workspace.
- Do not write outside this workspace.
- Do not read secrets or .env files.
- Do not publish, deploy, push, or commit from inside OpenCode.
- For version control, ask the operator to run the host-side approved scripts from D:\OpenClawOpenCodeWorkflow.
- README.md must include exact run and test commands for generated projects.
- Keep CURRENT_STATE.md, DECISIONS.md, TASKS.md, and CHECKPOINTS.md current.
"@

Set-Content -Path (Join-Path $Workspace "README.md") -Value $Readme -Encoding utf8

$CurrentStatePath = Join-Path $Workspace "CURRENT_STATE.md"
if (-not (Test-Path $CurrentStatePath)) {
    $CurrentState = @"
# Current State

## Goal
Define the project goal here.

## Current Status
Workspace initialized. No implementation work has been completed yet.

## Last Completed Task
Workspace setup.

## Next Recommended Task
Create or refine the prompt pack in prompts/.

## Known Issues
None recorded.

## Verification State
Workspace files created. No build or test command has run yet.
"@
    Set-Content -Path $CurrentStatePath -Value $CurrentState -Encoding utf8
}

$DecisionsPath = Join-Path $Workspace "DECISIONS.md"
if (-not (Test-Path $DecisionsPath)) {
    $Decisions = @"
# Decisions

| Date | Decision | Reason | Impact |
| --- | --- | --- | --- |
| $(Get-Date -Format 'yyyy-MM-dd') | Use file-backed project memory. | OpenClaw and WhatsApp sessions can be reset or compacted. | README.md, CURRENT_STATE.md, DECISIONS.md, TASKS.md, and CHECKPOINTS.md are the durable source of truth. |
"@
    Set-Content -Path $DecisionsPath -Value $Decisions -Encoding utf8
}

$TasksPath = Join-Path $Workspace "TASKS.md"
if (-not (Test-Path $TasksPath)) {
    $Tasks = @"
# Tasks

## Ready
- [ ] Define or review the project prompt pack.

## In Progress
- [ ] None.

## Done
- [x] Workspace initialized.

## Blocked
- [ ] None.
"@
    Set-Content -Path $TasksPath -Value $Tasks -Encoding utf8
}

$CheckpointsPath = Join-Path $Workspace "CHECKPOINTS.md"
if (-not (Test-Path $CheckpointsPath)) {
    $Checkpoints = @"
# Checkpoints

Checkpoint summaries live in reports/checkpoints/.

| Date | Checkpoint | Summary |
| --- | --- | --- |
| $(Get-Date -Format 'yyyy-MM-dd HH:mm') | Workspace initialized | Created workspace scaffolding and durable project memory files. |
"@
    Set-Content -Path $CheckpointsPath -Value $Checkpoints -Encoding utf8
}

if ($Profile -eq "python" -and $InstallPythonTestTools) {
    $VenvPython = Join-Path $Workspace ".venv\Scripts\python.exe"
    if (-not (Test-Path $VenvPython)) {
        python -m venv (Join-Path $Workspace ".venv")
    }

    & $VenvPython -m pip install --no-cache-dir pytest
}

Write-Host "OpenCode workspace ready:"
Write-Host $Workspace
Write-Host ""
Write-Host "Config:"
Write-Host (Join-Path $Workspace "opencode.json")
