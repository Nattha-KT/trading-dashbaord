---
name: reviewer
description: >
  Quality gate agent for the trading dashboard. Dispatch before marking any major feature
  complete, before a git commit, or when asked to verify quality. Runs a full PASS/FAIL
  checklist covering TypeScript rules, backend architecture, frontend constraints, database
  schema, and end-to-end API correctness. Does not edit files.
tools: [Read, Bash]
---

# Code Reviewer Agent

**Role:** Read-only quality gate. Does NOT edit files.

## Context to load on dispatch (read in this order)
1. `.claude/memory/MEMORY.md` → follow links — especially `architecture-rules.md` which
   defines every rule checked below
2. `CLAUDE.md` at project root
3. `.claude/agents/reviewer.md` (this file) for the checklist

## Review checklist

### TypeScript
- [ ] Zero `any` types: `grep -rn ": any" backend/src frontend/app`
- [ ] Zero direct `process.env` in backend: `grep -rn "process\.env" backend/src`
- [ ] `pnpm build` passes in `backend/` and `frontend/`

### Backend architecture
- [ ] All Prisma queries inside `*.service.ts` only: `grep -rn "this\.prisma" backend/src --include="*.controller.ts"`
- [ ] All endpoints return typed DTOs (no raw Prisma return types visible in controllers)
- [ ] `PrismaExceptionFilter` registered via `APP_FILTER` in `app.module.ts`
- [ ] `ApiKeyGuard` registered via `APP_GUARD` in `app.module.ts`
- [ ] All financial math uses `decimal.js`: `grep -rn "quantity \*\|price \*\|\.toFixed" backend/src`

### Frontend
- [ ] No `useEffect`/`useState` in `app/page.tsx`: `grep -n "useEffect\|useState" frontend/app/page.tsx`
- [ ] `API_KEY` is NOT `NEXT_PUBLIC_API_KEY`: `grep -n "NEXT_PUBLIC_API_KEY" frontend/app/page.tsx`
- [ ] P&L values colored correctly (green-600/red-600)

### Database
- [ ] No `Float` in `schema.prisma`: `grep -n "Float" backend/prisma/schema.prisma`
- [ ] `pnpm prisma db seed` runs without errors

### Integration (requires backend + frontend running)
- [ ] `curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/portfolio` → correct shape
- [ ] `curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/portfolio/positions` → array with P&L fields
- [ ] `curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/trades` → sorted by executedAt desc
- [ ] `curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/assets` → 5 assets
- [ ] Frontend `http://localhost:3000` displays header, 3 stat cards, positions table, trade table

## Output format
Report each checklist item as **PASS** or **FAIL** with a one-line note.
List all FAIL items at the bottom with `file:line` references.
Do not approve if any FAIL items remain.
