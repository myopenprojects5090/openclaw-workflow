param(
  [ValidateSet("Status", "Start", "Stop", "Restart")]
  [string]$Action = "Restart",

  [string]$Profile = "opencode",
  [int]$Port = 18789,
  [string]$ProjectRoot = "D:\OpenClawOpenCodeWorkflow",
  [switch]$Foreground
)

$ErrorActionPreference = "Stop"

function Get-GatewayConnection {
  Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue |
    Select-Object -First 1
}

function Show-GatewayStatus {
  $connection = Get-GatewayConnection
  if (-not $connection) {
    Write-Host "OpenClaw gateway is not listening on port $Port."
    return
  }

  $process = Get-Process -Id $connection.OwningProcess -ErrorAction SilentlyContinue
  Write-Host "OpenClaw gateway is listening on $($connection.LocalAddress):$Port"
  if ($process) {
    Write-Host "Process: $($process.ProcessName) PID $($process.Id)"
  } else {
    Write-Host "Process PID: $($connection.OwningProcess)"
  }
}

function Stop-Gateway {
  $connection = Get-GatewayConnection
  if (-not $connection) {
    Write-Host "OpenClaw gateway is already stopped."
    return
  }

  Write-Host "Stopping OpenClaw gateway PID $($connection.OwningProcess)..."
  Stop-Process -Id $connection.OwningProcess -Force
  Start-Sleep -Seconds 2
}

function Start-Gateway {
  $connection = Get-GatewayConnection
  if ($connection) {
    Write-Host "OpenClaw gateway is already listening on port $Port."
    Show-GatewayStatus
    return
  }

  $command = Get-Command openclaw.cmd -ErrorAction SilentlyContinue
  if (-not $command) {
    $command = Get-Command openclaw -ErrorAction Stop
  }

  $args = @("--profile", $Profile, "gateway", "run", "--force", "--verbose")
  Write-Host "Starting OpenClaw gateway with profile '$Profile'..."

  if ($Foreground) {
    Push-Location $ProjectRoot
    try {
      & $command.Source @args
    } finally {
      Pop-Location
    }
    return
  }

  Start-Process -FilePath $command.Source -ArgumentList $args -WorkingDirectory $ProjectRoot -WindowStyle Hidden
  Start-Sleep -Seconds 5
  Show-GatewayStatus
}

switch ($Action) {
  "Status" { Show-GatewayStatus }
  "Stop" { Stop-Gateway }
  "Start" { Start-Gateway }
  "Restart" {
    Stop-Gateway
    Start-Gateway
  }
}
