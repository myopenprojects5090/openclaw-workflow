param(
    [Parameter(Mandatory = $true)]
    [string]$Project,

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [string]$Message,

    [string]$PromptFile,

    [string]$Model = "lmstudio/qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k",

    [string]$Image = "local-opencode-executor:1.17.6",

    [switch]$Build,

    [switch]$Json,

    [switch]$ListModels,

    [switch]$Version
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Dockerfile = Join-Path $Root "docker\opencode\Dockerfile"

$SafeProject = $Project -replace '[^A-Za-z0-9_.-]', '-'
$SafeProject = $SafeProject.Trim(".-_")
if (-not $SafeProject) {
    $SafeProject = "default"
}

$Workspace = Join-Path $WorkspaceRoot $SafeProject
if (-not (Test-Path $Workspace)) {
    throw "Workspace does not exist. Run setup first: .\setup-opencode-workspace.ps1 -Project `"$SafeProject`" -LmStudioBaseUrl `"http://host.docker.internal:1234/v1`""
}

if ($Build) {
    docker build -t $Image -f $Dockerfile (Join-Path $Root "docker\opencode")
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

$ImageExists = docker image inspect $Image 2>$null
if (-not $ImageExists) {
    throw "Docker image not found: $Image. Build it first with -Build."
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

$ContainerArgs = @(
    "run",
    "--rm",
    "--cpus", "2.0",
    "--memory", "4g",
    "--pids-limit", "256",
    "--security-opt", "no-new-privileges:true",
    "--cap-drop", "ALL",
    "--read-only",
    "--tmpfs", "/tmp:rw,nosuid,nodev,size=512m",
    "--tmpfs", "/home/opencode:rw,nosuid,nodev,size=512m,uid=10001,gid=10001,mode=700",
    "--add-host", "host.docker.internal:host-gateway",
    "-v", "${Workspace}:/workspace",
    "-w", "/workspace",
    $Image
)

if ($Version) {
    $ContainerArgs += @("--version")
}
elseif ($ListModels) {
    $ContainerArgs += @("models", "lmstudio")
}
else {
    if (-not $Message) {
        throw "Provide -Message, -PromptFile, -ListModels, or -Version."
    }

    $ContainerArgs += @("run", "--model", $Model)
    if ($Json) {
        $ContainerArgs += @("--format", "json")
    }
    $ContainerArgs += $Message
}

docker @ContainerArgs
exit $LASTEXITCODE
