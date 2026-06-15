param(
  [string]$GroupId = "120363408995578433@g.us",
  [string]$Agent = "main",
  [string]$SessionDir = "C:\Users\Jack\.openclaw-opencode\agents\main\sessions"
)

$ErrorActionPreference = "Stop"

$indexPath = Join-Path $SessionDir "sessions.json"
$key = "agent:$Agent:whatsapp:group:$GroupId"

if (-not (Test-Path -LiteralPath $indexPath)) {
  throw "Session index not found: $indexPath"
}

$listener = Get-NetTCPConnection -LocalPort 18789 -State Listen -ErrorAction SilentlyContinue |
  Select-Object -First 1

if ($listener) {
  throw "OpenClaw gateway is running on port 18789. Stop it first with .\restart-openclaw-gateway.ps1 -Action Stop, then rerun this script."
}

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupPath = Join-Path $SessionDir "sessions.json.backup-$stamp"
Copy-Item -LiteralPath $indexPath -Destination $backupPath -Force

$json = Get-Content -LiteralPath $indexPath -Raw | ConvertFrom-Json

if ($json.PSObject.Properties.Name -contains $key) {
  $json.PSObject.Properties.Remove($key)
  $updated = $json | ConvertTo-Json -Depth 20
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($indexPath, $updated, $utf8NoBom)
  Write-Host "Removed active WhatsApp session mapping: $key"
} else {
  Write-Host "No active WhatsApp session mapping found: $key"
}

Write-Host "Backup: $backupPath"
Write-Host "Start the gateway with: .\restart-openclaw-gateway.ps1 -Action Start"
