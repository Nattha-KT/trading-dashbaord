# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A simulated trading dashboard — fullstack web app for viewing a paper-trade portfolio, open positions, trade history, and P&L. No real money or market data; all prices and trades are seeded.

## Stack

- **Backend:** NestJS + TypeScript, Prisma ORM, PostgreSQL 16 (via Docker)
- **Frontend:** Next.js 14 (App Router), TypeScript, Tailwind CSS
- **Package manager:** pnpm (monorepo — `backend/` and `frontend/` subdirectories)

## Development Commands

### Infrastructure
```bash
docker compose up -d          # Start PostgreSQL on port 5432
```

### Backend (`cd backend`)
```bash
pnpm dev                      # Start NestJS dev server (port 3001)
pnpm build                    # Compile TypeScript
pnpm prisma migrate dev       # Apply schema changes (run after every schema edit)
pnpm prisma db seed           # Seed demo data
pnpm prisma studio            # Open Prisma GUI
```

### Frontend (`cd frontend`)
```bash
pnpm dev                      # Start Next.js dev server (port 3000)
pnpm build && pnpm start      # Production build
```

## Architecture Rules (enforce strictly)

### Backend
- `PrismaModule` is `global: true` — imported once in `AppModule`, injected everywhere without re-importing
- Controllers handle HTTP only — no business logic, no Prisma calls
- Services own all business logic and all Prisma queries
- All responses use typed DTOs; never return raw Prisma objects
- `PrismaExceptionFilter` catches `PrismaClientKnownRequestError` globally (P2002 → 409, P2025 → 404)
- `ApiKeyGuard` is applied globally via `APP_GUARD` — checks `x-api-key` header against `API_KEY` env var
- Use `ConfigService` from `@nestjs/config` for all env vars — never `process.env` directly in backend code
- Use `decimal.js` for all financial arithmetic — never plain JS number math

### Frontend
- `app/page.tsx` is a server component — fetches data at request time with `fetch()` + API key header
- No `useEffect`, no client-side data fetching
- Tailwind utility classes only — no custom CSS files

## Strict Rules

- **Never** use `any` type in TypeScript
- **Never** use `Float` in Prisma schema — always `Decimal`
- **Never** access `process.env` directly in backend code — use `ConfigService` (frontend uses `process.env` normally)
- **Never** put business logic or Prisma calls in controllers
- **Always** use `decimal.js` for financial arithmetic
- **Always** format monetary values to 2 decimal places for display

## Naming Conventions

| Thing | Convention |
|---|---|
| Files | `kebab-case` |
| Classes | `PascalCase` |
| Variables/functions | `camelCase` |
| DB tables | `snake_case` (via `@@map`) |
| Env vars | `SCREAMING_SNAKE_CASE` |

## Prisma Schema Rules

- All `id` fields: `@default(uuid())`
- All monetary/price fields: `Decimal` (not `Float`)
- All timestamp fields: `DateTime @default(now())`
- Use Prisma enums for status/type fields
- Add `@@index` on all foreign keys and commonly queried fields
- Use `@@map` for snake_case table names in PostgreSQL
- Never edit migration files manually — only `pnpm prisma migrate dev`

## Environment Variables

**`backend/.env`**
```
DATABASE_URL="postgresql://postgres:postgres@localhost:5432/trading_db"
API_KEY="dev-secret-key-123"
PORT=3001
```

**`frontend/.env.local`**
```
NEXT_PUBLIC_API_URL=http://localhost:3001
API_KEY=dev-secret-key-123
```

## API Endpoints

All endpoints require `x-api-key` header.

| Method | Path | Description |
|---|---|---|
| GET | `/portfolio` | Portfolio summary (cash + totalPositionValue) |
| GET | `/portfolio/positions` | Open positions with unrealized P&L |
| GET | `/trades` | Trade history, sorted by `executedAt` desc |
| GET | `/assets` | All assets with current prices |

P&L calculations (`marketValue`, `unrealizedPnl`, `unrealizedPnlPct`) are computed in the service layer using `decimal.js`, not in DB queries.

## Git Conventions

- Commit after each module is working
- Commit message format: `feat(module): description`

## Build Order

When implementing from scratch, follow this sequence:
1. `docker-compose.yml` → `docker compose up -d`
2. Scaffold NestJS backend → install deps (prisma, @prisma/client, @nestjs/config, class-validator, class-transformer, decimal.js)
3. Write `prisma/schema.prisma` → `pnpm prisma migrate dev --name init`
4. Write `prisma/seed.ts` → `pnpm prisma db seed`
5. Implement `PrismaModule` + `PrismaService`
6. Implement `AssetsModule`, `PortfolioModule`, `TradesModule`
7. Add `PrismaExceptionFilter` and `ApiKeyGuard` globally
8. Scaffold Next.js frontend → build dashboard server component
