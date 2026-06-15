param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [Parameter(Mandatory = $true)]
    [string]$Branch,

    [Parameter(Mandatory = $true)]
    [string]$Message,

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [switch]$Yes
)

$ErrorActionPreference = "Stop"
if (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
    $PSNativeCommandUseErrorActionPreference = $false
}

function Resolve-Workspace {
    param([string]$Name)

    $safeName = ($Name -replace '[^A-Za-z0-9_.-]', '-').Trim(".-_")
    if (-not $safeName) {
        throw "Project name is empty after sanitization."
    }

    $root = (Resolve-Path $WorkspaceRoot).Path
    $workspace = Join-Path $root $safeName
    if (-not (Test-Path $workspace)) {
        throw "Workspace does not exist: $workspace"
    }

    $resolved = (Resolve-Path $workspace).Path
    if (-not $resolved.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Resolved workspace is outside WorkspaceRoot: $resolved"
    }

    return $resolved
}

if ($Branch -notmatch '^[A-Za-z0-9._/-]{1,120}$' -or $Branch.Contains("..") -or $Branch.StartsWith("/") -or $Branch.EndsWith("/")) {
    throw "Branch name is not allowed: $Branch"
}

if (-not $Message.Trim()) {
    throw "Commit message is required."
}

$Workspace = Resolve-Workspace -Name $Project

$oldErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = "Continue"
git -C $Workspace rev-parse --is-inside-work-tree 2>$null | Out-Null
$ErrorActionPreference = $oldErrorActionPreference
if ($LASTEXITCODE -ne 0) {
    throw "Workspace is not a git repository: $Workspace"
}

$CurrentBranch = git -C $Workspace branch --show-current
if ($CurrentBranch -ne $Branch) {
    git -C $Workspace switch $Branch 2>$null
    if ($LASTEXITCODE -ne 0) {
        git -C $Workspace switch -c $Branch
        if ($LASTEXITCODE -ne 0) {
            exit $LASTEXITCODE
        }
    }
}

$Status = git -C $Workspace status --short
if (-not $Status) {
    Write-Host "No changes to commit."
    exit 0
}

Write-Host "Workspace: $Workspace"
Write-Host "Branch: $Branch"
Write-Host ""
Write-Host "Changes:"
$Status
Write-Host ""
Write-Host "Diff stat:"
git -C $Workspace diff --stat

if (-not $Yes) {
    $answer = Read-Host "Stage all changes in this workspace and create the commit? Type YES to continue"
    if ($answer -ne "YES") {
        Write-Host "Commit cancelled."
        exit 1
    }
}

git -C $Workspace add -A
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

git -C $Workspace commit -m $Message
exit $LASTEXITCODE
