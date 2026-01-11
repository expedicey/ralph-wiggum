#!/bin/bash

# Ralph Wiggum Slash Commands for Bash/Zsh
# Add to your .bashrc or .zshrc:
#   source /path/to/slash-commands.sh

# Set the path to your Ralph installation
RALPH_PATH="${RALPH_PATH:-$(dirname "${BASH_SOURCE[0]}")}"

# /ralph-loop command
/ralph-loop() {
    "$RALPH_PATH/ralph.sh" "$@"
}

# /cancel-ralph command
/cancel-ralph() {
    "$RALPH_PATH/ralph-cancel.sh"
}

# /ralph-status command
/ralph-status() {
    local state_file=".ralph/state.json"
    if [[ -f "$state_file" ]]; then
        echo -e "\033[0;36m🔄 Ralph loop is ACTIVE\033[0m"
        echo "   Iteration: $(jq -r '.iteration' "$state_file")"
        echo "   Started: $(jq -r '.started_at' "$state_file")"
        local prompt=$(jq -r '.prompt' "$state_file")
        echo "   Prompt: ${prompt:0:50}..."
    else
        echo -e "\033[0;37m⚪ No active Ralph loop\033[0m"
    fi
}

# /ralph-help command
/ralph-help() {
    cat << 'EOF'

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

EOF
}

echo "✅ Ralph slash commands loaded: /ralph-loop, /cancel-ralph, /ralph-status, /ralph-help"
