param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces"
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

Write-Host "Workspace: $Workspace"

$oldErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = "Continue"
git -C $Workspace rev-parse --is-inside-work-tree 2>$null | Out-Null
$ErrorActionPreference = $oldErrorActionPreference
if ($LASTEXITCODE -ne 0) {
    Write-Host "Git: not a repository"
    exit 0
}

Write-Host ""
Write-Host "Branch:"
git -C $Workspace branch --show-current

Write-Host ""
Write-Host "Remotes:"
git -C $Workspace remote -v

Write-Host ""
Write-Host "Status:"
git -C $Workspace status --short

Write-Host ""
Write-Host "Diff stat:"
git -C $Workspace diff --stat

Write-Host ""
Write-Host "Recent commits:"
$oldErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = "Continue"
git -C $Workspace rev-parse --verify HEAD 2>$null | Out-Null
$ErrorActionPreference = $oldErrorActionPreference
if ($LASTEXITCODE -eq 0) {
    git -C $Workspace log --oneline -5
} else {
    Write-Host "No commits yet."
}
