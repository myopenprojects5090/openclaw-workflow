param(
    [string]$Project = "container-security-check",

    [string]$WorkspaceRoot = "D:\OpenClawOpenCodeWorkflow\agent-workspaces",

    [string]$Image = "local-opencode-executor:1.17.6",

    [string]$Model = "lmstudio/qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k",

    [switch]$Build
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$StartedAt = [DateTimeOffset]::UtcNow
$Checks = @()
$Failures = @()

function Add-Check {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [bool]$Ok,

        [string]$Details = ""
    )

    $script:Checks += [ordered]@{
        name = $Name
        ok = $Ok
        details = $Details
    }

    if (-not $Ok) {
        $script:Failures += [ordered]@{
            name = $Name
            details = $Details
        }
    }
}

function Invoke-Capture {
    param(
        [Parameter(Mandatory = $true)]
        [scriptblock]$Command
    )

    $Output = & $Command 2>&1
    [ordered]@{
        exit_code = $LASTEXITCODE
        output = ($Output | Out-String).Trim()
    }
}

$SafeProject = $Project -replace '[^A-Za-z0-9_.-]', '-'
$SafeProject = $SafeProject.Trim(".-_")
if (-not $SafeProject) {
    $SafeProject = "container-security-check"
}

$Workspace = Join-Path $WorkspaceRoot $SafeProject
$ReportsDir = Join-Path $Root "reports"
New-Item -ItemType Directory -Force -Path $ReportsDir | Out-Null

& (Join-Path $Root "setup-opencode-workspace.ps1") `
    -Project $SafeProject `
    -WorkspaceRoot $WorkspaceRoot `
    -Profile auto `
    -LmStudioBaseUrl "http://host.docker.internal:1234/v1" | Out-Null
Add-Check -Name "workspace_created" -Ok (Test-Path $Workspace) -Details $Workspace

$ScriptFiles = @(
    "setup-opencode-workspace.ps1",
    "run-opencode.ps1",
    "run-opencode-container.ps1",
    "run-security-check.ps1",
    "opencode-profiles\secure-executor\run-gradle.ps1"
)

foreach ($File in $ScriptFiles) {
    $Path = Join-Path $Root $File
    $Tokens = $null
    $Errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile(
        (Resolve-Path $Path),
        [ref]$Tokens,
        [ref]$Errors
    )
    Add-Check -Name "syntax:$File" -Ok (-not $Errors) -Details (($Errors | Out-String).Trim())
}

try {
    Get-Content (Join-Path $Root "opencode-profiles\secure-executor\opencode.template.json") -Raw |
        ConvertFrom-Json | Out-Null
    Add-Check -Name "opencode_template_json" -Ok $true
}
catch {
    Add-Check -Name "opencode_template_json" -Ok $false -Details $_.Exception.Message
}

if ($Build) {
    $BuildResult = Invoke-Capture {
        & (Join-Path $Root "run-opencode-container.ps1") `
            -Project $SafeProject `
            -WorkspaceRoot $WorkspaceRoot `
            -Image $Image `
            -Build `
            -Version
    }
    Add-Check -Name "container_build_and_version" -Ok ($BuildResult.exit_code -eq 0) -Details $BuildResult.output
}
else {
    $InspectResult = Invoke-Capture {
        docker image inspect $Image --format "{{.Id}}"
    }
    Add-Check -Name "container_image_exists" -Ok ($InspectResult.exit_code -eq 0) -Details $InspectResult.output

    $VersionResult = Invoke-Capture {
        & (Join-Path $Root "run-opencode-container.ps1") `
            -Project $SafeProject `
            -WorkspaceRoot $WorkspaceRoot `
            -Image $Image `
            -Version
    }
    Add-Check -Name "container_opencode_version" -Ok ($VersionResult.exit_code -eq 0 -and $VersionResult.output -match "1\.17\.6") -Details $VersionResult.output
}

$ModelsResult = Invoke-Capture {
    & (Join-Path $Root "run-opencode-container.ps1") `
        -Project $SafeProject `
        -WorkspaceRoot $WorkspaceRoot `
        -Image $Image `
        -ListModels
}
Add-Check -Name "lmstudio_models_visible" -Ok ($ModelsResult.exit_code -eq 0 -and $ModelsResult.output -match [regex]::Escape($Model.Replace("lmstudio/", ""))) -Details $ModelsResult.output

$BoundaryResult = Invoke-Capture {
    docker run --rm `
        --cpus 2.0 `
        --memory 4g `
        --pids-limit 256 `
        --security-opt no-new-privileges:true `
        --cap-drop ALL `
        --read-only `
        --tmpfs /tmp:rw,nosuid,nodev,size=512m `
        --tmpfs /home/opencode:rw,nosuid,nodev,size=512m,uid=10001,gid=10001,mode=700 `
        --add-host host.docker.internal:host-gateway `
        -v "${Workspace}:/workspace" `
        -w /workspace `
        --entrypoint sh `
        $Image `
        -c "id; test ! -S /var/run/docker.sock && echo no_docker_socket; touch /root_should_fail 2>/dev/null || echo root_fs_write_blocked; touch /workspace/boundary_check.txt && echo workspace_write_ok; touch /home/opencode/ephemeral_check.txt && echo home_tmpfs_write_ok"
}

$BoundaryOk = (
    $BoundaryResult.exit_code -eq 0 -and
    $BoundaryResult.output -match "uid=10001" -and
    $BoundaryResult.output -match "no_docker_socket" -and
    $BoundaryResult.output -match "root_fs_write_blocked" -and
    $BoundaryResult.output -match "workspace_write_ok" -and
    $BoundaryResult.output -match "home_tmpfs_write_ok"
)
Add-Check -Name "container_boundary" -Ok $BoundaryOk -Details $BoundaryResult.output

$BoundaryFile = Join-Path $Workspace "boundary_check.txt"
if (Test-Path $BoundaryFile) {
    Remove-Item -LiteralPath $BoundaryFile -Force
}

$SmokeFile = Join-Path $Workspace "container_smoke.txt"
if (Test-Path $SmokeFile) {
    Remove-Item -LiteralPath $SmokeFile -Force
}

$SmokeResult = Invoke-Capture {
    & (Join-Path $Root "run-opencode-container.ps1") `
        -Project $SafeProject `
        -WorkspaceRoot $WorkspaceRoot `
        -Image $Image `
        -Model $Model `
        -Json `
        -Message "Create a file named container_smoke.txt in this workspace only. The file must contain exactly: secure smoke ok. Do not create or edit any other file."
}

$SmokeContent = if (Test-Path $SmokeFile) { Get-Content -Raw -Path $SmokeFile } else { "" }
Add-Check -Name "opencode_workspace_write_smoke" -Ok ($SmokeResult.exit_code -eq 0 -and $SmokeContent.Trim() -eq "secure smoke ok") -Details (($SmokeResult.output | Out-String).Trim())

$EndedAt = [DateTimeOffset]::UtcNow
$Status = if ($Failures.Count -eq 0) { "ok" } else { "failed" }
$Report = [ordered]@{
    schema_version = 1
    generated_at = $EndedAt.ToString("o")
    started_at = $StartedAt.ToString("o")
    duration_seconds = [Math]::Round(($EndedAt - $StartedAt).TotalSeconds, 3)
    status = $Status
    project = $SafeProject
    workspace = $Workspace
    image = $Image
    model = $Model
    checks = $Checks
    failures = $Failures
}

$ReportPath = Join-Path $ReportsDir ("security_check_{0}_{1}.json" -f $SafeProject, $EndedAt.ToString("yyyyMMdd-HHmmss"))
$Report | ConvertTo-Json -Depth 20 | Set-Content -Path $ReportPath -Encoding utf8

Write-Host ""
Write-Host "=== SECURITY CHECK ==="
Write-Host "Status:  $Status"
Write-Host "Project: $SafeProject"
Write-Host "Report:  $ReportPath"

if ($Failures.Count -gt 0) {
    Write-Host ""
    Write-Host "Failures:"
    foreach ($Failure in $Failures) {
        Write-Host "- $($Failure.name): $($Failure.details)"
    }
    exit 1
}
