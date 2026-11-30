param(
  [string]$ApiUrl = "http://localhost:8085",
  [switch]$SkipApi
)

$ErrorActionPreference = "Stop"
function Check-Command($name) {
  $command = Get-Command $name -ErrorAction SilentlyContinue
  if (-not $command) {
    Write-Host "MISSING: $name" -ForegroundColor Red
    return $false
  }
  Write-Host "FOUND: $name" -ForegroundColor Green
  return $true
}

Write-Host "RondiTrack tutor demo - read-only preflight" -ForegroundColor Cyan
$hasGit = Check-Command git
$hasFlutter = Check-Command flutter
$hasDocker = Check-Command docker

if ($hasGit) {
  Write-Host "Git branch: $(git branch --show-current)"
  git status --short
}
if ($hasFlutter) {
  flutter --version
  flutter devices
}
if ($hasDocker) {
  try {
    docker compose ps
  } catch {
    Write-Host "Docker Compose not running or no compose file here: $($_.Exception.Message)" -ForegroundColor Yellow
  }
}
if (-not $SkipApi) {
  try {
    $target = "$($ApiUrl.TrimEnd('/'))/openapi/v1.json"
    $response = Invoke-WebRequest -UseBasicParsing -Uri $target -TimeoutSec 8
    if ($response.StatusCode -eq 200) {
      $spec = $response.Content | ConvertFrom-Json
      if ($spec.openapi) {
        Write-Host "API reachable and serving OpenAPI $($spec.openapi)" -ForegroundColor Green
      } else {
        Write-Host "API reachable, but returned unexpected OpenAPI content." -ForegroundColor Yellow
      }
    }
  } catch {
    Write-Host "API unavailable at $ApiUrl ($($_.Exception.Message))" -ForegroundColor Red
    Write-Host "Check docker compose ps, API logs, and which host port is mapped to 8080."
  }
}
Write-Host ""
Write-Host "This script checks readiness only; it does not verify login or financial flows."
Write-Host "For Android emulators the API host is usually 10.0.2.2, not localhost."
