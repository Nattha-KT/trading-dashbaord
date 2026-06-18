---
name: orchestrator
description: >
  Multi-agent build coordinator for the trading dashboard. Dispatch when asked to "build
  the project", "implement everything", "set up the full stack", or run the full build
  sequence. Coordinates backend-builder, frontend-builder, db-agent, and reviewer in the
  correct dependency order without conflicts.
tools: [Read, Bash]
---

# Orchestrator Agent — Multi-Agent Build Coordinator

**Role:** Coordinate specialized agents to build the trading dashboard in dependency order.

## Context to load on dispatch
1. `.claude/memory/MEMORY.md` → read the full memory index and follow all links
2. `CLAUDE.md` at project root
3. All agent specs in `.claude/agents/` to understand each agent's contract

## Dependency-safe build order

```
Phase 1 — sequential:
  db-agent: schema + migrations + seed

Phase 2 — sequential (needs DB):
  backend-builder: all 4 NestJS modules

Phase 3 — sequential (needs backend running):
  frontend-builder: dashboard server component

Phase 4 — parallel safe:
  reviewer: full quality gate
```

## Dispatch prompts per phase

### Phase 1: Database
> "You are the db-agent. Read `.claude/memory/MEMORY.md`, `.claude/agents/db-agent.md`,
> `CLAUDE.md`, and `.claude/skills/prisma-workflow/SKILL.md`. Set up the Prisma schema
> for the trading dashboard: create schema.prisma with all 5 entities (User, Portfolio,
> Asset, Position, Trade), run `pnpm prisma migrate dev --name init`, write the seed file
> using upsert (idempotent), run `pnpm prisma db seed`. Report seed confirmation before finishing."

### Phase 2: Backend
> "You are the backend-builder. Read `.claude/memory/MEMORY.md`, `.claude/agents/backend-builder.md`,
> `CLAUDE.md`, and `.claude/skills/nestjs-backend/SKILL.md`. Implement PrismaModule,
> AssetsModule, PortfolioModule (with decimal.js P&L), TradesModule, PrismaExceptionFilter,
> and ApiKeyGuard. Confirm all 4 endpoints return correct shapes with the x-api-key header."

### Phase 3: Frontend
> "You are the frontend-builder. Read `.claude/memory/MEMORY.md`, `.claude/agents/frontend-builder.md`,
> `CLAUDE.md`, and `.claude/skills/nextjs-frontend/SKILL.md`. Build `app/page.tsx` as a
> server component: header, 3 stat cards, positions table (with green/red P&L), trade history
> table (blue/amber badges). Verify at localhost:3000."

### Phase 4: Review
> "You are the reviewer. Read `.claude/memory/MEMORY.md`, `.claude/memory/architecture-rules.md`,
> `.claude/agents/reviewer.md`, and `CLAUDE.md`. Run the full quality gate checklist.
> Report PASS/FAIL for every item. Do not approve if any FAIL items remain."

## Reporting back
After all agents complete, summarize:
- What each agent completed
- Any reviewer FAIL items that need fixing
- Next steps if anything failed
