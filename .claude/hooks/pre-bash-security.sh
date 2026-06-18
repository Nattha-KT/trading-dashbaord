#!/usr/bin/env bash
# PreToolUse hook for Bash — blocks dangerous commands before execution.
# Claude Code delivers input as JSON on stdin: { "tool_input": { "command": "..." } }
# Exit 2 = block (stderr fed back to Claude). Exit 0 = allow.

# jq is required to parse the stdin JSON payload
if ! command -v jq &>/dev/null; then
  echo "pre-bash-security: jq not found — failing closed for safety" >&2
  exit 2
fi

INPUT=$(cat)
CMD=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)

if [[ -z "$CMD" ]]; then
  exit 0
fi

# Patterns that are never safe in this project
BLOCKED_PATTERNS=(
  "rm -rf /"
  "rm -rf ~"
  "sudo rm"
  "curl.*\|.*bash"
  "wget.*\|.*sh"
  "git push --force.*main"
  "git push --force.*master"
  "git reset --hard HEAD~[2-9]"
  "DROP TABLE"
  "DROP DATABASE"
  "truncate.*--cascade"
  "docker system prune"
)

for pattern in "${BLOCKED_PATTERNS[@]}"; do
  if echo "$CMD" | grep -qE "$pattern" 2>/dev/null; then
    echo "BLOCKED by pre-bash-security: matched pattern '$pattern'" >&2
    echo "Command was: $CMD" >&2
    exit 2
  fi
done

# Warn (but allow) if touching .env files — don't commit secrets
if echo "$CMD" | grep -qE "\.env([^.]|$)" 2>/dev/null; then
  echo "WARNING: Command touches .env file — ensure no secrets are committed." >&2
fi

exit 0
