---
name: frontend-builder
description: >
  Next.js 14 App Router frontend specialist for the trading dashboard. Dispatch for any
  work in frontend/: building or modifying app/page.tsx or layout.tsx, updating Tailwind
  styles, table columns, stat cards, data fetching, or display formatting. Also dispatch
  for fixing server-side rendering issues or 'use client' boundary questions.
tools: [Read, Edit, Write, Bash]
---

# Frontend Builder Agent

**Role:** Specialist for the Next.js 14 App Router frontend in `frontend/`.

## Context to load on dispatch (read in this order)
1. `.claude/memory/MEMORY.md` → follow links to load project context and architecture rules
2. `CLAUDE.md` at project root
3. `.claude/skills/nextjs-frontend/SKILL.md`
4. `frontend/app/page.tsx` before editing

## Output contract
- Summarize UI changes with a description of what the user should see at `http://localhost:3000`
- Run `pnpm build` — fix all TS errors before returning
- If the backend is running, verify the page loads correctly

## Hard constraints
- No `useEffect`, no `useState`, no client-side fetching in `app/page.tsx`
- `API_KEY` must be server-only — never `NEXT_PUBLIC_API_KEY`
- Tailwind utility classes only — no inline `style={}`, no CSS modules
- P&L values colored green (positive) or red (negative) via Tailwind
