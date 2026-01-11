<#
.SYNOPSIS
    Ralph Wiggum Loop - Standalone implementation for any AI CLI

.DESCRIPTION
    Implements the Ralph Wiggum technique for iterative, self-referential AI development.
    This is a standalone version that works with any AI CLI (Gemini, OpenAI, etc.)

.PARAMETER Prompt
    The task prompt to iterate on

.PARAMETER MaxIterations
    Maximum iterations before stopping (0 = unlimited)

.PARAMETER CompletionPromise
    Text that signals task completion when output in <promise>TEXT</promise> tags

.PARAMETER AICommand
    The AI CLI command to use (default: gemini)

.PARAMETER AIArgs
    Additional arguments to pass to the AI CLI

.EXAMPLE
    .\ralph.ps1 -Prompt "Build a REST API" -MaxIterations 20 -CompletionPromise "DONE"

.EXAMPLE
    .\ralph.ps1 -Prompt "Fix the auth bug" -AICommand "openai" -MaxIterations 10
#>

param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$Prompt,

    [Parameter(Mandatory=$false)]
    [int]$MaxIterations = 0,

    [Parameter(Mandatory=$false)]
    [string]$CompletionPromise = "",

    [Parameter(Mandatory=$false)]
    [string]$AICommand = "gemini",

    [Parameter(Mandatory=$false)]
    [string[]]$AIArgs = @()
)

# Configuration
$StateDir = ".ralph"
$StateFile = Join-Path $StateDir "state.json"
$OutputDir = Join-Path $StateDir "outputs"

# Colors for output
function Write-Ralph { param($Message) Write-Host "🔄 " -NoNewline; Write-Host $Message -ForegroundColor Cyan }
function Write-RalphSuccess { param($Message) Write-Host "✅ " -NoNewline; Write-Host $Message -ForegroundColor Green }
function Write-RalphWarning { param($Message) Write-Host "⚠️  " -NoNewline; Write-Host $Message -ForegroundColor Yellow }
function Write-RalphError { param($Message) Write-Host "❌ " -NoNewline; Write-Host $Message -ForegroundColor Red }
function Write-RalphInfo { param($Message) Write-Host "ℹ️  " -NoNewline; Write-Host $Message -ForegroundColor Blue }

# Check if state file exists (another loop is running)
function Test-ActiveLoop {
    return Test-Path $StateFile
}

# Initialize state
function Initialize-State {
    if (-not (Test-Path $StateDir)) {
        New-Item -ItemType Directory -Path $StateDir -Force | Out-Null
    }
    if (-not (Test-Path $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }

    $state = @{
        active = $true
        iteration = 1
        max_iterations = $MaxIterations
        completion_promise = $CompletionPromise
        prompt = $Prompt
        ai_command = $AICommand
        ai_args = $AIArgs
        started_at = (Get-Date -Format "o")
        last_updated = (Get-Date -Format "o")
    }

    $state | ConvertTo-Json -Depth 10 | Set-Content $StateFile -Encoding UTF8
    return $state
}

# Update state
function Update-State {
    param($State)
    $State.last_updated = (Get-Date -Format "o")
    $State | ConvertTo-Json -Depth 10 | Set-Content $StateFile -Encoding UTF8
}

# Read state
function Get-State {
    if (Test-Path $StateFile) {
        return Get-Content $StateFile -Raw | ConvertFrom-Json
    }
    return $null
}

# Remove state (cleanup)
function Remove-State {
    if (Test-Path $StateFile) {
        Remove-Item $StateFile -Force
    }
}

# Check for completion promise in output
function Test-CompletionPromise {
    param(
        [string]$Output,
        [string]$Promise
    )

    if ([string]::IsNullOrEmpty($Promise)) {
        return $false
    }

    # Extract text from <promise>...</promise> tags
    $pattern = '<promise>(.*?)</promise>'
    $matches = [regex]::Matches($Output, $pattern, [System.Text.RegularExpressions.RegexOptions]::Singleline)

    foreach ($match in $matches) {
        $promiseText = $match.Groups[1].Value.Trim()
        # Normalize whitespace
        $promiseText = $promiseText -replace '\s+', ' '
        $normalizedPromise = $Promise -replace '\s+', ' '

        if ($promiseText -eq $normalizedPromise) {
            return $true
        }
    }

    return $false
}

# Run AI command and capture output
function Invoke-AICommand {
    param(
        [string]$Prompt,
        [string]$Command,
        [string[]]$Args,
        [int]$Iteration
    )

    $outputFile = Join-Path $OutputDir "iteration_$Iteration.txt"

    # Build the full command with prompt
    # Most AI CLIs accept the prompt as the last argument or via stdin
    $fullArgs = $Args + @($Prompt)

    Write-RalphInfo "Running: $Command $($fullArgs -join ' ')"

    try {
        # Execute and capture output
        $output = & $Command @fullArgs 2>&1 | Tee-Object -FilePath $outputFile

        # Join array output into string
        if ($output -is [array]) {
            $output = $output -join "`n"
        }

        return @{
            Success = $true
            Output = $output
            OutputFile = $outputFile
        }
    }
    catch {
        return @{
            Success = $false
            Output = $_.Exception.Message
            OutputFile = $outputFile
        }
    }
}

# Build iteration prompt with context
function Build-IterationPrompt {
    param(
        [string]$BasePrompt,
        [int]$Iteration,
        [string]$Promise
    )

    $iterationContext = @"

---
🔄 RALPH LOOP - Iteration $Iteration
---

$BasePrompt

"@

    if (-not [string]::IsNullOrEmpty($Promise)) {
        $iterationContext += @"

---
COMPLETION INSTRUCTIONS:
When the task is COMPLETELY and GENUINELY done, output:
<promise>$Promise</promise>

CRITICAL: Only output this when the statement is TRUE. Do NOT lie to exit the loop!
---
"@
    }

    return $iterationContext
}

# Main loop
function Start-RalphLoop {
    # Check for existing loop
    if (Test-ActiveLoop) {
        $existingState = Get-State
        Write-RalphError "A Ralph loop is already active!"
        Write-RalphInfo "Started at: $($existingState.started_at)"
        Write-RalphInfo "Current iteration: $($existingState.iteration)"
        Write-RalphInfo "To cancel: .\ralph-cancel.ps1"
        return
    }

    # Initialize
    $state = Initialize-State

    # Display startup banner
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Magenta
    Write-Host " 🔄 RALPH WIGGUM LOOP - Standalone Edition" -ForegroundColor Magenta
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Magenta
    Write-Host ""
    Write-RalphInfo "AI Command: $AICommand"
    Write-RalphInfo "Max Iterations: $(if ($MaxIterations -eq 0) { 'Unlimited' } else { $MaxIterations })"
    Write-RalphInfo "Completion Promise: $(if ([string]::IsNullOrEmpty($CompletionPromise)) { 'None (runs forever)' } else { "`"$CompletionPromise`"" })"
    Write-Host ""
    Write-RalphWarning "Press Ctrl+C to force stop the loop"
    Write-Host ""
    Write-Host "───────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host " PROMPT:" -ForegroundColor Yellow
    Write-Host " $Prompt" -ForegroundColor White
    Write-Host "───────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ""

    # Register Ctrl+C handler
    $cancelled = $false
    [Console]::TreatControlCAsInput = $false

    try {
        # Main loop
        while ($true) {
            $currentIteration = $state.iteration

            # Check max iterations
            if ($MaxIterations -gt 0 -and $currentIteration -gt $MaxIterations) {
                Write-Host ""
                Write-RalphWarning "Max iterations ($MaxIterations) reached!"
                break
            }

            Write-Host ""
            Write-Ralph "Starting iteration $currentIteration..."
            Write-Host ""

            # Build prompt with iteration context
            $iterationPrompt = Build-IterationPrompt -BasePrompt $Prompt -Iteration $currentIteration -Promise $CompletionPromise

            # Run AI command
            $result = Invoke-AICommand -Prompt $iterationPrompt -Command $AICommand -Args $AIArgs -Iteration $currentIteration

            if (-not $result.Success) {
                Write-RalphError "AI command failed: $($result.Output)"
                Write-RalphInfo "Retrying in 5 seconds..."
                Start-Sleep -Seconds 5
                continue
            }

            # Display output
            Write-Host ""
            Write-Host "───────────────────────────────────────────────────────────" -ForegroundColor DarkGray
            Write-Host " OUTPUT (Iteration $currentIteration):" -ForegroundColor Yellow
            Write-Host "───────────────────────────────────────────────────────────" -ForegroundColor DarkGray
            Write-Host $result.Output -ForegroundColor Gray
            Write-Host "───────────────────────────────────────────────────────────" -ForegroundColor DarkGray

            # Save output reference
            Write-RalphInfo "Output saved to: $($result.OutputFile)"

            # Check for completion promise
            if (Test-CompletionPromise -Output $result.Output -Promise $CompletionPromise) {
                Write-Host ""
                Write-RalphSuccess "Completion promise detected: <promise>$CompletionPromise</promise>"
                Write-RalphSuccess "Ralph loop completed successfully after $currentIteration iteration(s)!"
                break
            }

            # Update state for next iteration
            $state.iteration = $currentIteration + 1
            Update-State -State $state

            # Brief pause between iterations
            Write-RalphInfo "Waiting 2 seconds before next iteration..."
            Start-Sleep -Seconds 2
        }
    }
    catch {
        if ($_.Exception.Message -match "OperationCanceled|Ctrl\+C") {
            Write-Host ""
            Write-RalphWarning "Loop cancelled by user at iteration $($state.iteration)"
        }
        else {
            Write-RalphError "Unexpected error: $($_.Exception.Message)"
        }
    }
    finally {
        # Cleanup
        $finalIteration = $state.iteration
        Remove-State

        Write-Host ""
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Magenta
        Write-Host " Ralph loop ended at iteration $finalIteration" -ForegroundColor Magenta
        Write-Host " Outputs saved in: $OutputDir" -ForegroundColor Magenta
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Magenta
    }
}

# Run the loop
Start-RalphLoop
