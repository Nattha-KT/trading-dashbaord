---
name: trading-dashboard-project-context
description: Core context for the trading dashboard workshop project — stack, goals, and constraints
metadata:
  type: project
---

This is a **workshop/educational project** — a simulated trading dashboard with no real money or market data.
All prices and trades are seeded. The goal is best practices across the full stack, not speed.

**Why:** Workshop focused on code quality, proper architecture, and maintainability.
**How to apply:** Prioritize correctness and clean patterns over shortcuts. Every decision should
be explainable as a best-practice example.

## Stack (non-negotiable)
- Backend: NestJS + TypeScript + Prisma + PostgreSQL 16 (Docker)
- Frontend: Next.js 14 App Router + TypeScript + Tailwind CSS
- Package manager: pnpm
- Monorepo: `backend/` and `frontend/` subdirectories

## Scope
- 4 REST endpoints (GET only), API key auth, read-only UI
- No WebSockets, no auth UI, no order execution, no charts, no deployment

## Key contacts / seed user
- Demo user: Alex Trader (alex@demo.com)
- Portfolio: Main Portfolio, starting cash 85,000
