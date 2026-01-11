#!/bin/bash

# Cancel an active Ralph Wiggum loop

STATE_DIR=".ralph"
STATE_FILE="$STATE_DIR/state.json"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

if [[ ! -f "$STATE_FILE" ]]; then
    echo -e "${YELLOW}⚠️  No active Ralph loop found.${NC}"
    exit 0
fi

# Read state info
iteration=$(jq -r '.iteration' "$STATE_FILE" 2>/dev/null || echo "unknown")
started_at=$(jq -r '.started_at' "$STATE_FILE" 2>/dev/null || echo "unknown")

# Remove state file
rm -f "$STATE_FILE"

echo -e "${GREEN}✅ Ralph loop cancelled!${NC}"
echo -e "${BLUE}ℹ️  Was at iteration: $iteration${NC}"
echo -e "${BLUE}ℹ️  Started at: $started_at${NC}"
echo -e "${BLUE}ℹ️  Outputs preserved in: $STATE_DIR/outputs${NC}"
