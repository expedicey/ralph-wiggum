# Ralph Wiggum Slash Commands for PowerShell
# Add this to your PowerShell profile: notepad $PROFILE
#
# After adding, restart PowerShell or run: . $PROFILE

# Set the path to your Ralph installation
$script:RALPH_PATH = "c:\Users\dice\Documents\fun\claude-code-main\plugins\ralph-wiggum\standalone"

function global:/ralph-loop {
    <#
    .SYNOPSIS
        Start a Ralph Wiggum loop

    .EXAMPLE
        /ralph-loop "Build a REST API" --max-iterations 20 --completion-promise "DONE"
    #>
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Arguments
    )

    # Parse the arguments to convert -- style to PowerShell -style
    $prompt = ""
    $maxIterations = 0
    $completionPromise = ""
    $aiCommand = "gemini"
    $aiArgs = @()

    $i = 0
    while ($i -lt $Arguments.Count) {
        switch ($Arguments[$i]) {
            "--max-iterations" {
                $maxIterations = [int]$Arguments[$i + 1]
                $i += 2
            }
            "--completion-promise" {
                $completionPromise = $Arguments[$i + 1]
                $i += 2
            }
            "--ai-command" {
                $aiCommand = $Arguments[$i + 1]
                $i += 2
            }
            "--ai-args" {
                $aiArgs = $Arguments[$i + 1] -split ' '
                $i += 2
            }
            default {
                # Collect prompt parts
                if (-not $Arguments[$i].StartsWith("--")) {
                    if ($prompt -eq "") {
                        $prompt = $Arguments[$i]
                    }
                    else {
                        $prompt += " " + $Arguments[$i]
                    }
                }
                $i++
            }
        }
    }

    # Build the command
    $params = @{
        Prompt = $prompt
    }

    if ($maxIterations -gt 0) { $params.MaxIterations = $maxIterations }
    if ($completionPromise -ne "") { $params.CompletionPromise = $completionPromise }
    if ($aiCommand -ne "gemini") { $params.AICommand = $aiCommand }
    if ($aiArgs.Count -gt 0) { $params.AIArgs = $aiArgs }

    & "$script:RALPH_PATH\ralph.ps1" @params
}

function global:/cancel-ralph {
    <#
    .SYNOPSIS
        Cancel an active Ralph loop
    #>
    & "$script:RALPH_PATH\ralph-cancel.ps1"
}

function global:/ralph-status {
    <#
    .SYNOPSIS
        Check Ralph loop status
    #>
    $stateFile = ".ralph\state.json"
    if (Test-Path $stateFile) {
        $state = Get-Content $stateFile -Raw | ConvertFrom-Json
        Write-Host "🔄 Ralph loop is ACTIVE" -ForegroundColor Cyan
        Write-Host "   Iteration: $($state.iteration)" -ForegroundColor White
        Write-Host "   Started: $($state.started_at)" -ForegroundColor Gray
        Write-Host "   Prompt: $($state.prompt.Substring(0, [Math]::Min(50, $state.prompt.Length)))..." -ForegroundColor Gray
    }
    else {
        Write-Host "⚪ No active Ralph loop" -ForegroundColor Gray
    }
}

function global:/ralph-help {
    <#
    .SYNOPSIS
        Show Ralph help
    #>
    Write-Host @"

🔄 RALPH WIGGUM - Slash Commands
================================

  /ralph-loop "prompt" [options]   Start a new Ralph loop
  /cancel-ralph                    Cancel active loop
  /ralph-status                    Check if loop is running
  /ralph-help                      Show this help

OPTIONS:
  --max-iterations N               Limit iterations (default: unlimited)
  --completion-promise "TEXT"      Phrase that signals completion
  --ai-command CMD                 AI CLI to use (default: gemini)

EXAMPLES:
  /ralph-loop "Build a REST API" --max-iterations 20 --completion-promise "DONE"
  /ralph-loop "Fix auth bug" --ai-command openai --max-iterations 10

"@ -ForegroundColor Cyan
}

Write-Host "✅ Ralph slash commands loaded: /ralph-loop, /cancel-ralph, /ralph-status, /ralph-help" -ForegroundColor Green
