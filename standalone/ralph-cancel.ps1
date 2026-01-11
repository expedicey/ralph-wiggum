<#
.SYNOPSIS
    Cancel an active Ralph Wiggum loop

.DESCRIPTION
    Stops any running Ralph loop by removing the state file

.EXAMPLE
    .\ralph-cancel.ps1
#>

$StateDir = ".ralph"
$StateFile = Join-Path $StateDir "state.json"

function Write-RalphSuccess { param($Message) Write-Host "✅ " -NoNewline; Write-Host $Message -ForegroundColor Green }
function Write-RalphWarning { param($Message) Write-Host "⚠️  " -NoNewline; Write-Host $Message -ForegroundColor Yellow }
function Write-RalphInfo { param($Message) Write-Host "ℹ️  " -NoNewline; Write-Host $Message -ForegroundColor Blue }

if (-not (Test-Path $StateFile)) {
    Write-RalphWarning "No active Ralph loop found."
    exit 0
}

try {
    $state = Get-Content $StateFile -Raw | ConvertFrom-Json
    $iteration = $state.iteration
    $startedAt = $state.started_at

    Remove-Item $StateFile -Force

    Write-RalphSuccess "Ralph loop cancelled!"
    Write-RalphInfo "Was at iteration: $iteration"
    Write-RalphInfo "Started at: $startedAt"
    Write-RalphInfo "Outputs preserved in: $StateDir\outputs"
}
catch {
    Write-Host "❌ Error reading state file: $($_.Exception.Message)" -ForegroundColor Red
    # Still try to remove it
    Remove-Item $StateFile -Force -ErrorAction SilentlyContinue
}
