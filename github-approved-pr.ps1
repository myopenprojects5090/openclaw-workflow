param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [Parameter(Mandatory = $true)]
    [string]$Title,

    [string]$Body = "",

    [string]$Base = "main",

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [switch]$Draft,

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

$Workspace = Resolve-Workspace -Name $Project

$oldErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = "Continue"
git -C $Workspace rev-parse --is-inside-work-tree 2>$null | Out-Null
$ErrorActionPreference = $oldErrorActionPreference
if ($LASTEXITCODE -ne 0) {
    throw "Workspace is not a git repository: $Workspace"
}

$Branch = git -C $Workspace branch --show-current
if (-not $Branch) {
    throw "Cannot create a PR from a detached HEAD."
}

$Remote = git -C $Workspace remote get-url origin
if ($LASTEXITCODE -ne 0 -or -not ($Remote -match 'github\.com[:/]')) {
    throw "Remote 'origin' must point to GitHub. Current origin: $Remote"
}

$Status = git -C $Workspace status --short
if ($Status) {
    throw "Workspace has uncommitted changes. Commit first with git-approved-commit.ps1."
}

gh auth status
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI is not authenticated. Run: gh auth login --hostname github.com --git-protocol https --web"
}

Write-Host "Workspace: $Workspace"
Write-Host "Remote: $Remote"
Write-Host "Branch: $Branch"
Write-Host "Base: $Base"
Write-Host "Title: $Title"

if (-not $Yes) {
    $answer = Read-Host "Push this branch and create a GitHub PR? Type YES to continue"
    if ($answer -ne "YES") {
        Write-Host "PR cancelled."
        exit 1
    }
}

git -C $Workspace push -u origin $Branch
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$args = @("pr", "create", "--base", $Base, "--head", $Branch, "--title", $Title)
if ($Body.Trim()) {
    $args += @("--body", $Body)
} else {
    $args += @("--fill")
}
if ($Draft) {
    $args += "--draft"
}

Push-Location $Workspace
try {
    gh @args
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
