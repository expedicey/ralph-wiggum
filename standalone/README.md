# Ralph Wiggum Loop - Standalone Edition

A standalone implementation of the Ralph Wiggum iterative AI development loop that works independently with any AI CLI.

## Features

- ✅ **Full Feature Parity** - All original Ralph functionality
- ✅ **Cross-Platform** - PowerShell (Windows) and Bash (macOS/Linux)
- ✅ **AI-Agnostic** - Works with Gemini, OpenAI, or any CLI-based AI
- ✅ **Completion Promise** - `<promise>TEXT</promise>` detection
- ✅ **Max Iterations** - Safety limit for runaway loops
- ✅ **State Persistence** - Survives terminal restarts
- ✅ **Output Logging** - All iterations saved to files

## Quick Start

### Windows (PowerShell)

```powershell
# Basic loop with max iterations
.\ralph.ps1 -Prompt "Build a REST API for todos" -MaxIterations 20

# With completion promise
.\ralph.ps1 -Prompt "Create user auth system" -CompletionPromise "DONE" -MaxIterations 50

# Custom AI command
.\ralph.ps1 -Prompt "Fix the auth bug" -AICommand "openai" -MaxIterations 10
```

### macOS/Linux (Bash)

```bash
# Make executable
chmod +x ralph.sh ralph-cancel.sh

# Basic loop
./ralph.sh "Build a REST API" --max-iterations 20

# With completion promise
./ralph.sh "Create user auth" --completion-promise "DONE" --max-iterations 50

# Custom AI command
./ralph.sh "Fix bug" --ai-command openai --max-iterations 10
```

## Enable Slash Commands (Optional)

Enable `/ralph-loop` style commands in your terminal:

### Windows (PowerShell)

```powershell
# Add to your PowerShell profile
notepad $PROFILE

# Paste this line and save:
. "c:\Users\dice\Documents\fun\claude-code-main\plugins\ralph-wiggum\standalone\slash-commands.ps1"
```

### macOS/Linux (Bash/Zsh)

```bash
# Add to ~/.bashrc or ~/.zshrc
echo 'source "/path/to/ralph-wiggum/standalone/slash-commands.sh"' >> ~/.bashrc
source ~/.bashrc
```

### Slash Commands Available

| Command | Description |
|---------|-------------|
| `/ralph-loop "prompt" [opts]` | Start a Ralph loop |
| `/cancel-ralph` | Cancel active loop |
| `/ralph-status` | Check if loop is running |
| `/ralph-help` | Show help |

## Usage

### Arguments

| Argument | PowerShell | Bash | Description |
|----------|-----------|------|-------------|
| Prompt | `-Prompt "text"` | `"text"` | The task to iterate on |
| Max Iterations | `-MaxIterations N` | `--max-iterations N` | Limit iterations (0 = unlimited) |
| Completion Promise | `-CompletionPromise "text"` | `--completion-promise "text"` | Phrase that signals completion |
| AI Command | `-AICommand "cmd"` | `--ai-command cmd` | CLI to use (default: gemini) |
| AI Args | `-AIArgs @("arg1")` | `--ai-args "args"` | Extra args for AI CLI |

### Cancelling a Loop

```powershell
# PowerShell
.\ralph-cancel.ps1

# Bash
./ralph-cancel.sh
```

## How It Works

1. **Initialization**: Creates `.ralph/state.json` with loop configuration
2. **Loop**: Repeatedly calls your AI CLI with the prompt + iteration context
3. **Detection**: Checks each output for `<promise>YOUR_PHRASE</promise>`
4. **Termination**: Stops when promise detected, max iterations reached, or cancelled

## Completion Promise

When your task is done, the AI should output:

```
<promise>YOUR_COMPLETION_PROMISE</promise>
```

**Critical Rule**: The AI must ONLY output this when the statement is TRUE. Never lie to exit the loop!

## State & Outputs

```
.ralph/
├── state.json          # Current loop state
└── outputs/
    ├── iteration_1.txt # Output from iteration 1
    ├── iteration_2.txt # Output from iteration 2
    └── ...
```

## Configuring Different AI CLIs

### Google Gemini

```powershell
.\ralph.ps1 -AICommand "gemini" -Prompt "Build API" -MaxIterations 20
```

### OpenAI CLI

```powershell
.\ralph.ps1 -AICommand "openai" -AIArgs @("chat", "-m", "gpt-4") -Prompt "Build API"
```

### Anthropic Claude

```powershell
.\ralph.ps1 -AICommand "claude" -Prompt "Build API" -MaxIterations 20
```

### Custom Script

```powershell
.\ralph.ps1 -AICommand "python" -AIArgs @("my_ai_wrapper.py") -Prompt "Build API"
```

## Example Session

```
═══════════════════════════════════════════════════════════
 🔄 RALPH WIGGUM LOOP - Standalone Edition
═══════════════════════════════════════════════════════════

ℹ️  AI Command: gemini
ℹ️  Max Iterations: 20
ℹ️  Completion Promise: "ALL_TESTS_PASSING"

⚠️  Press Ctrl+C to force stop the loop

───────────────────────────────────────────────────────────
 PROMPT:
 Build a REST API with CRUD operations. Run tests after each change.
───────────────────────────────────────────────────────────

🔄 Starting iteration 1...

   [AI output here...]

ℹ️  Output saved to: .ralph/outputs/iteration_1.txt
ℹ️  Waiting 2 seconds before next iteration...

🔄 Starting iteration 2...

   [AI output here...]

✅ Completion promise detected: <promise>ALL_TESTS_PASSING</promise>
✅ Ralph loop completed successfully after 2 iteration(s)!
```

## Learn More

- [Original Ralph Technique](https://ghuntley.com/ralph/)
- [Ralph Orchestrator](https://github.com/mikeyobrien/ralph-orchestrator)
