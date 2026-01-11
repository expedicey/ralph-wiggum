#!/bin/bash

# Ralph Wiggum Loop - Standalone implementation for any AI CLI
# Bash version for macOS/Linux

set -euo pipefail

# Default values
PROMPT=""
MAX_ITERATIONS=0
COMPLETION_PROMISE=""
AI_COMMAND="gemini"
AI_ARGS=""

# State configuration
STATE_DIR=".ralph"
STATE_FILE="$STATE_DIR/state.json"
OUTPUT_DIR="$STATE_DIR/outputs"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
GRAY='\033[0;37m'
NC='\033[0m' # No Color

# Output functions
ralph_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
ralph_success() { echo -e "${GREEN}✅ $1${NC}"; }
ralph_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
ralph_error() { echo -e "${RED}❌ $1${NC}"; }
ralph_loop() { echo -e "${CYAN}🔄 $1${NC}"; }

# Show help
show_help() {
    cat << 'EOF'
Ralph Wiggum Loop - Standalone Edition (Bash)

USAGE:
    ./ralph.sh [OPTIONS] "PROMPT"

ARGUMENTS:
    PROMPT              The task prompt to iterate on (required)

OPTIONS:
    --max-iterations N  Maximum iterations before stopping (0 = unlimited)
    --completion-promise TEXT  Promise phrase that signals completion
    --ai-command CMD    AI CLI command to use (default: gemini)
    --ai-args "ARGS"    Additional arguments for AI CLI
    -h, --help          Show this help

EXAMPLES:
    ./ralph.sh "Build a REST API" --max-iterations 20 --completion-promise "DONE"
    ./ralph.sh "Fix the auth bug" --ai-command openai --max-iterations 10
    ./ralph.sh --completion-promise "COMPLETE" "Create user auth system"

COMPLETION:
    When the task is done, the AI should output:
    <promise>YOUR_COMPLETION_PROMISE</promise>

STOPPING:
    - Ctrl+C to force stop
    - ./ralph-cancel.sh to cancel from another terminal
    - Reaching --max-iterations limit
    - AI outputting the completion promise
EOF
}

# Parse arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            --max-iterations)
                MAX_ITERATIONS="$2"
                shift 2
                ;;
            --completion-promise)
                COMPLETION_PROMISE="$2"
                shift 2
                ;;
            --ai-command)
                AI_COMMAND="$2"
                shift 2
                ;;
            --ai-args)
                AI_ARGS="$2"
                shift 2
                ;;
            *)
                # Assume it's the prompt
                PROMPT="$1"
                shift
                ;;
        esac
    done

    if [[ -z "$PROMPT" ]]; then
        ralph_error "No prompt provided!"
        echo ""
        show_help
        exit 1
    fi
}

# Check for active loop
check_active_loop() {
    if [[ -f "$STATE_FILE" ]]; then
        return 0
    fi
    return 1
}

# Initialize state
initialize_state() {
    mkdir -p "$STATE_DIR" "$OUTPUT_DIR"
    
    cat > "$STATE_FILE" << EOF
{
    "active": true,
    "iteration": 1,
    "max_iterations": $MAX_ITERATIONS,
    "completion_promise": "$COMPLETION_PROMISE",
    "prompt": $(echo "$PROMPT" | jq -R .),
    "ai_command": "$AI_COMMAND",
    "started_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
    "last_updated": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
}

# Update state iteration
update_state_iteration() {
    local new_iteration=$1
    local tmp_file="${STATE_FILE}.tmp"
    
    jq ".iteration = $new_iteration | .last_updated = \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"" \
        "$STATE_FILE" > "$tmp_file" && mv "$tmp_file" "$STATE_FILE"
}

# Get current iteration
get_current_iteration() {
    jq -r '.iteration' "$STATE_FILE"
}

# Remove state
remove_state() {
    rm -f "$STATE_FILE"
}

# Check for completion promise in output
check_completion_promise() {
    local output="$1"
    local promise="$2"
    
    if [[ -z "$promise" ]]; then
        return 1
    fi
    
    # Extract text from <promise>...</promise> tags
    local promise_text
    promise_text=$(echo "$output" | perl -0777 -pe 's/.*?<promise>(.*?)<\/promise>.*/$1/s; s/^\s+|\s+$//g; s/\s+/ /g' 2>/dev/null || echo "")
    
    # Normalize and compare
    local normalized_promise
    normalized_promise=$(echo "$promise" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/[[:space:]]\+/ /g')
    
    if [[ "$promise_text" == "$normalized_promise" ]]; then
        return 0
    fi
    
    return 1
}

# Build iteration prompt
build_iteration_prompt() {
    local base_prompt="$1"
    local iteration="$2"
    local promise="$3"
    
    local prompt="
---
🔄 RALPH LOOP - Iteration $iteration
---

$base_prompt
"
    
    if [[ -n "$promise" ]]; then
        prompt+="
---
COMPLETION INSTRUCTIONS:
When the task is COMPLETELY and GENUINELY done, output:
<promise>$promise</promise>

CRITICAL: Only output this when the statement is TRUE. Do NOT lie to exit the loop!
---
"
    fi
    
    echo "$prompt"
}

# Run AI command
run_ai_command() {
    local prompt="$1"
    local iteration="$2"
    local output_file="$OUTPUT_DIR/iteration_$iteration.txt"
    
    ralph_info "Running: $AI_COMMAND $AI_ARGS \"[prompt]\""
    
    # Run the command and capture output
    if [[ -n "$AI_ARGS" ]]; then
        $AI_COMMAND $AI_ARGS "$prompt" 2>&1 | tee "$output_file"
    else
        $AI_COMMAND "$prompt" 2>&1 | tee "$output_file"
    fi
    
    return ${PIPESTATUS[0]}
}

# Cleanup on exit
cleanup() {
    local iteration
    iteration=$(get_current_iteration 2>/dev/null || echo "unknown")
    remove_state
    echo ""
    ralph_warning "Ralph loop ended at iteration $iteration"
    ralph_info "Outputs saved in: $OUTPUT_DIR"
}

# Main loop
main() {
    parse_args "$@"
    
    # Check for existing loop
    if check_active_loop; then
        ralph_error "A Ralph loop is already active!"
        ralph_info "To cancel: ./ralph-cancel.sh"
        exit 1
    fi
    
    # Initialize
    initialize_state
    
    # Set up trap for cleanup
    trap cleanup EXIT
    trap 'echo ""; ralph_warning "Loop cancelled by user"; exit 130' INT TERM
    
    # Display startup banner
    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${MAGENTA} 🔄 RALPH WIGGUM LOOP - Standalone Edition${NC}"
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    ralph_info "AI Command: $AI_COMMAND"
    ralph_info "Max Iterations: $(if [[ $MAX_ITERATIONS -eq 0 ]]; then echo 'Unlimited'; else echo $MAX_ITERATIONS; fi)"
    ralph_info "Completion Promise: $(if [[ -z "$COMPLETION_PROMISE" ]]; then echo 'None (runs forever)'; else echo "\"$COMPLETION_PROMISE\""; fi)"
    echo ""
    ralph_warning "Press Ctrl+C to force stop the loop"
    echo ""
    echo -e "${GRAY}───────────────────────────────────────────────────────────${NC}"
    echo -e "${YELLOW} PROMPT:${NC}"
    echo -e " $PROMPT"
    echo -e "${GRAY}───────────────────────────────────────────────────────────${NC}"
    echo ""
    
    # Main loop
    while true; do
        local current_iteration
        current_iteration=$(get_current_iteration)
        
        # Check max iterations
        if [[ $MAX_ITERATIONS -gt 0 ]] && [[ $current_iteration -gt $MAX_ITERATIONS ]]; then
            echo ""
            ralph_warning "Max iterations ($MAX_ITERATIONS) reached!"
            break
        fi
        
        echo ""
        ralph_loop "Starting iteration $current_iteration..."
        echo ""
        
        # Build prompt
        local iteration_prompt
        iteration_prompt=$(build_iteration_prompt "$PROMPT" "$current_iteration" "$COMPLETION_PROMISE")
        
        # Run AI and capture output
        local output_file="$OUTPUT_DIR/iteration_$current_iteration.txt"
        local output
        
        if ! output=$(run_ai_command "$iteration_prompt" "$current_iteration"); then
            ralph_error "AI command failed!"
            ralph_info "Retrying in 5 seconds..."
            sleep 5
            continue
        fi
        
        # Read output from file for checking
        output=$(cat "$output_file")
        
        echo ""
        ralph_info "Output saved to: $output_file"
        
        # Check for completion promise
        if check_completion_promise "$output" "$COMPLETION_PROMISE"; then
            echo ""
            ralph_success "Completion promise detected: <promise>$COMPLETION_PROMISE</promise>"
            ralph_success "Ralph loop completed successfully after $current_iteration iteration(s)!"
            trap - EXIT  # Don't run cleanup twice
            remove_state
            exit 0
        fi
        
        # Update for next iteration
        update_state_iteration $((current_iteration + 1))
        
        # Brief pause
        ralph_info "Waiting 2 seconds before next iteration..."
        sleep 2
    done
}

# Run
main "$@"
