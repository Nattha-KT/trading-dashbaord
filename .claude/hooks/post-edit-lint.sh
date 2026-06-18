#!/usr/bin/env bash
# PostToolUse hook for Edit/Write — warns on quality violations after file saves.
# Claude Code delivers input as JSON on stdin: { "tool_input": { "file_path": "..." } }
# Exit 0 always — this hook warns, never blocks.

if ! command -v jq &>/dev/null; then
  exit 0
fi

INPUT=$(cat)
FILE=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [[ -z "$FILE" ]] || [[ ! -f "$FILE" ]]; then
  exit 0
fi

# Only lint TypeScript/TSX files
if [[ "$FILE" != *.ts && "$FILE" != *.tsx ]]; then
  exit 0
fi

WARNINGS=()

# --- Backend-only rules ---
# (frontend uses process.env directly in Next.js server components — that's correct)
if [[ "$FILE" == */backend/* ]]; then
  if grep -qE "process\.env\." "$FILE" 2>/dev/null; then
    WARNINGS+=("WARN [$FILE]: Direct process.env access — use ConfigService instead (backend rule)")
  fi
fi

# --- Global TypeScript rules ---
if grep -qE ":\s*any([^a-zA-Z]|$)" "$FILE" 2>/dev/null; then
  WARNINGS+=("WARN [$FILE]: 'any' type found — use proper TypeScript types")
fi

# --- Prisma schema rules (if schema.prisma is accidentally named .ts — belt-and-suspenders) ---
if [[ "$FILE" == *schema* ]] && grep -qE "\bFloat\b" "$FILE" 2>/dev/null; then
  WARNINGS+=("WARN [$FILE]: Float type found — use Decimal for monetary values")
fi

# --- Frontend server component rules ---
if [[ "$FILE" == */frontend/app/* ]] && [[ "$FILE" != */frontend/app/api/* ]]; then
  if ! grep -qE "^'use client'" "$FILE" 2>/dev/null; then
    if grep -qE "useEffect|useState|useRef" "$FILE" 2>/dev/null; then
      WARNINGS+=("WARN [$FILE]: React hook in what looks like a server component — add 'use client' if intentional")
    fi
  fi
fi

for w in "${WARNINGS[@]}"; do
  echo "$w" >&2
done

exit 0
