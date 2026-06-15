param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [string]$Message,

    [string]$PromptFile,

    [string]$Model = "lmstudio/qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k",

    [switch]$Json,

    [switch]$Tui
)

$ErrorActionPreference = "Stop"

$SafeProject = $Project -replace '[^A-Za-z0-9_.-]', '-'
$SafeProject = $SafeProject.Trim(".-_")
if (-not $SafeProject) {
    $SafeProject = "default"
}

$Workspace = Join-Path $WorkspaceRoot $SafeProject
if (-not (Test-Path $Workspace)) {
    throw "Workspace does not exist. Run setup first: .\setup-opencode-workspace.ps1 -Project `"$SafeProject`""
}

$OpenCode = "opencode"
if (-not (Get-Command $OpenCode -ErrorAction SilentlyContinue)) {
    $Fallback = "C:\Users\Jack\.opencode\bin\opencode.exe"
    if (-not (Test-Path $Fallback)) {
        throw "OpenCode executable not found on PATH or at $Fallback"
    }
    $OpenCode = $Fallback
}

if ($Tui) {
    & $OpenCode $Workspace --model $Model
    exit $LASTEXITCODE
}

if ($PromptFile) {
    $ResolvedPrompt = $PromptFile
    if (-not [System.IO.Path]::IsPathRooted($ResolvedPrompt)) {
        $ResolvedPrompt = Join-Path $Workspace $PromptFile
    }
    if (-not (Test-Path $ResolvedPrompt)) {
        throw "Prompt file not found: $ResolvedPrompt"
    }
    $Message = Get-Content -Raw -Path $ResolvedPrompt
}

if (-not $Message) {
    throw "Provide -Message, -PromptFile, or -Tui."
}

$OpenCodeArgs = @("run", "--model", $Model)
if ($Json) {
    $OpenCodeArgs += @("--format", "json")
}
$OpenCodeArgs += $Message

Push-Location $Workspace
try {
    & $OpenCode @OpenCodeArgs
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
