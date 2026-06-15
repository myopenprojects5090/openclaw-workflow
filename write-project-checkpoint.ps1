param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [Parameter(Mandatory = $true)]
    [string]$Summary,

    [string]$Verification = "Not recorded.",

    [string]$NextStep = "Not recorded."
)

$ErrorActionPreference = "Stop"

$SafeProject = $Project -replace '[^A-Za-z0-9_.-]', '-'
$SafeProject = $SafeProject.Trim(".-_")
if (-not $SafeProject) {
    $SafeProject = "default"
}

$Workspace = Join-Path $WorkspaceRoot $SafeProject
if (-not (Test-Path $Workspace)) {
    throw "Workspace does not exist: $Workspace"
}

$CheckpointDir = Join-Path $Workspace "reports\checkpoints"
New-Item -ItemType Directory -Force -Path $CheckpointDir | Out-Null

$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$HumanTime = Get-Date -Format "yyyy-MM-dd HH:mm"
$CheckpointFile = Join-Path $CheckpointDir "$Stamp.md"

$Content = @"
# Checkpoint $HumanTime

## Summary
$Summary

## Files Changed
Review `git status` or workspace file listings for details.

## Verification
$Verification

## Next Step
$NextStep
"@

Set-Content -Path $CheckpointFile -Value $Content -Encoding utf8

$IndexPath = Join-Path $Workspace "CHECKPOINTS.md"
if (-not (Test-Path $IndexPath)) {
    Set-Content -Path $IndexPath -Value "# Checkpoints`n`n| Date | Checkpoint | Summary |`n| --- | --- | --- |" -Encoding utf8
}

Add-Content -Path $IndexPath -Value "| $HumanTime | reports/checkpoints/$Stamp.md | $Summary |"

Write-Host "Checkpoint written:"
Write-Host $CheckpointFile
