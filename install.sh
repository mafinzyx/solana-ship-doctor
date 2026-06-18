#!/usr/bin/env bash
# Solana Ship Doctor — installer
# Copies the skill into ~/.claude/skills/ and the /solana-doctor command into ~/.claude/commands/
set -euo pipefail

GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
COMMANDS_DIR="${CLAUDE_COMMANDS_DIR:-$HOME/.claude/commands}"
SKILL_PATH="$SKILLS_DIR/solana-ship-doctor"

echo ""
echo -e "${CYAN}Solana Ship Doctor — installer${NC}"
echo -e "  skill   → ${SKILL_PATH}"
echo -e "  command → ${COMMANDS_DIR}/solana-doctor.md"
echo ""

# Skill
mkdir -p "$SKILLS_DIR"
if [ -d "$SKILL_PATH" ]; then
  echo -e "${YELLOW}→${NC} replacing existing install"
  rm -rf "$SKILL_PATH"
fi
mkdir -p "$SKILL_PATH"
cp -r "$SCRIPT_DIR/skill/." "$SKILL_PATH/"
echo -e "${GREEN}✓${NC} skill installed"

# Command (optional, best-effort)
if [ -f "$SCRIPT_DIR/commands/solana-doctor.md" ]; then
  mkdir -p "$COMMANDS_DIR"
  cp "$SCRIPT_DIR/commands/solana-doctor.md" "$COMMANDS_DIR/solana-doctor.md"
  echo -e "${GREEN}✓${NC} /solana-doctor command installed"
fi

echo ""
echo -e "${GREEN}Done.${NC} In Claude Code, paste a failing build/deploy error, or run ${CYAN}/solana-doctor${NC}."
echo ""
