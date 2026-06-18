# Project Requirements: Simulated Trading Dashboard

**Document type:** Business Analyst Requirements + Technical Spec  
**For use with:** Claude Code (paste this entire document to start)  
**Target completion:** ~3 hours  
**Last updated:** 2026-06-18

---

## 1. Project Overview

Build a simulated trading dashboard — a fullstack web application where a user can view a paper-trade portfolio, see open positions, log trades, and monitor P&L. No real money, no real market data. All prices and trades are simulated/seeded.

This is a **workshop project** focused on best practices across the full stack. Every decision should prioritize code quality, proper architecture, and maintainability over speed.

---

## 2. Tech Stack (Non-negotiable)

| Layer | Technology |
|---|---|
| Backend | NestJS (TypeScript) |
| ORM | Prisma |
| Database | PostgreSQL (via Docker) |
| Frontend | Next.js 14 (App Router, TypeScript) |
| Styling | Tailwind CSS |
| Dev DB GUI | DBeaver (local, student connects manually) |
| Container | Docker Compose (Postgres only) |
| Package manager | pnpm |

---

## 3. Scope (3-hour constraint)

### In scope
- Docker Compose to spin up PostgreSQL
- Prisma schema with migrations and seed data
- NestJS REST API (4 endpoints)
- Next.js dashboard page (read-only UI)
- Basic auth header check (API key via env var, no full JWT)

### Out of scope (explicitly excluded)
- Real-time price streaming (WebSocket)
- User registration / login UI
- Buy/sell order execution
- Charts/graphs (numbers only, no chart library)
- Deployment (local only)
- Full JWT auth (simplified API key is enough)

---

## 4. Data Model (Prisma Schema)

Claude Code must implement the following schema in `prisma/schema.prisma`. Follow these rules strictly:

- Use `uuid` as the default for all `id` fields (`@default(uuid())`)
- Use `Decimal` (never `Float`) for all monetary and price values
- Use `DateTime` with `@default(now())` for all created timestamps
- Use Prisma enums for status and type fields
- Add `@@index` on all foreign keys and commonly queried fields
- Use `@@map` to use snake_case table names in PostgreSQL

### Entities

#### User
```
id          String    @id @default(uuid())
email       String    @unique
name        String
createdAt   DateTime  @default(now())
portfolios  Portfolio[]
```

#### Portfolio
```
id          String    @id @default(uuid())
name        String
cash        Decimal   @default(100000.00)  // starting paper cash
userId      String
user        User      @relation(...)
positions   Position[]
trades      Trade[]
createdAt   DateTime  @default(now())
@@index([userId])
```

#### Asset
```
id          String    @id @default(uuid())
symbol      String    @unique  // e.g. AAPL, BTC, TSLA
name        String
currentPrice Decimal
assetType   AssetType // enum: STOCK, CRYPTO, ETF
positions   Position[]
trades      Trade[]
```

#### Position (currently held)
```
id            String    @id @default(uuid())
portfolioId   String
assetId       String
quantity      Decimal
averageCost   Decimal   // average price paid per unit
portfolio     Portfolio @relation(...)
asset         Asset     @relation(...)
createdAt     DateTime  @default(now())
@@unique([portfolioId, assetId])
@@index([portfolioId])
```

#### Trade (history log)
```
id            String      @id @default(uuid())
portfolioId   String
assetId       String
tradeType     TradeType   // enum: BUY, SELL
quantity      Decimal
price         Decimal     // price at time of trade
total         Decimal     // quantity * price
portfolio     Portfolio   @relation(...)
asset         Asset       @relation(...)
executedAt    DateTime    @default(now())
@@index([portfolioId])
@@index([assetId])
```

#### Enums
```
enum AssetType { STOCK CRYPTO ETF }
enum TradeType { BUY SELL }
```

---

## 5. Seed Data

The seed script (`prisma/seed.ts`) must create:

- 1 user: `{ name: "Alex Trader", email: "alex@demo.com" }`
- 1 portfolio: `{ name: "Main Portfolio", cash: 85000.00 }`
- 5 assets:
  - AAPL (Apple Inc.) — STOCK — price: 189.50
  - TSLA (Tesla Inc.) — STOCK — price: 245.30
  - BTC (Bitcoin) — CRYPTO — price: 67400.00
  - ETH (Ethereum) — CRYPTO — price: 3520.00
  - SPY (S&P 500 ETF) — ETF — price: 524.10
- 3 open positions (held by the portfolio):
  - AAPL: 50 shares @ avg cost 175.00
  - BTC: 0.5 units @ avg cost 58000.00
  - SPY: 20 shares @ avg cost 510.00
- 5 trades (history):
  - BUY 50 AAPL @ 175.00
  - BUY 0.5 BTC @ 58000.00
  - BUY 30 SPY @ 510.00
  - SELL 10 SPY @ 518.00
  - BUY 20 SPY @ 510.00

---

## 6. Backend — NestJS API

### Project structure
```
src/
  app.module.ts
  prisma/
    prisma.module.ts       // global module
    prisma.service.ts      // extends PrismaClient, onModuleInit/Destroy
  portfolio/
    portfolio.module.ts
    portfolio.controller.ts
    portfolio.service.ts
    dto/
      portfolio-response.dto.ts
  trades/
    trades.module.ts
    trades.controller.ts
    trades.service.ts
  assets/
    assets.module.ts
    assets.controller.ts
    assets.service.ts
  common/
    filters/
      prisma-exception.filter.ts  // never leak Prisma errors to client
    guards/
      api-key.guard.ts
```

### Architecture rules (enforce strictly)
- `PrismaModule` must be `global: true` — imported once in `AppModule`, injected everywhere
- Controllers only handle HTTP — no business logic, no Prisma calls
- Services own all business logic and Prisma queries
- All responses must use typed DTOs (class with typed properties), never return raw Prisma objects directly
- `PrismaExceptionFilter` must catch `PrismaClientKnownRequestError` and return clean HTTP errors (e.g. P2002 → 409 Conflict, P2025 → 404 Not Found)
- Never use `any` type anywhere
- Use `ConfigService` from `@nestjs/config` for all env vars — never `process.env` directly in code

### API endpoints

#### GET /portfolio
Returns the portfolio summary for the demo user.

Response shape:
```json
{
  "id": "uuid",
  "name": "Main Portfolio",
  "cash": "85000.00",
  "totalPositionValue": "38965.00",
  "totalValue": "123965.00",
  "owner": { "name": "Alex Trader", "email": "alex@demo.com" }
}
```
Note: `totalPositionValue` = sum of (position.quantity × asset.currentPrice) across all positions. Calculated in the service layer, not in the DB query.

#### GET /portfolio/positions
Returns all open positions with unrealized P&L.

Response shape (array):
```json
[
  {
    "id": "uuid",
    "symbol": "AAPL",
    "name": "Apple Inc.",
    "assetType": "STOCK",
    "quantity": "50",
    "averageCost": "175.00",
    "currentPrice": "189.50",
    "marketValue": "9475.00",
    "unrealizedPnl": "725.00",
    "unrealizedPnlPct": "8.29"
  }
]
```
Note: All P&L calculations must be done in the service using `Decimal.js` arithmetic — never plain JS number math.

#### GET /trades
Returns trade history, sorted by `executedAt` descending.

Response shape (array):
```json
[
  {
    "id": "uuid",
    "symbol": "AAPL",
    "tradeType": "BUY",
    "quantity": "50",
    "price": "175.00",
    "total": "8750.00",
    "executedAt": "2026-06-01T10:00:00.000Z"
  }
]
```

#### GET /assets
Returns all assets with current prices.

Response shape (array):
```json
[
  { "id": "uuid", "symbol": "AAPL", "name": "Apple Inc.", "assetType": "STOCK", "currentPrice": "189.50" }
]
```

### Auth
All endpoints are protected by a simple `ApiKeyGuard`. The guard checks the `x-api-key` header against an env var `API_KEY`. Return `401 Unauthorized` if missing or wrong. Apply the guard globally in `AppModule` with `APP_GUARD`.

---

## 7. Environment Variables

### Backend `.env`
```
DATABASE_URL="postgresql://postgres:postgres@localhost:5432/trading_db"
API_KEY="dev-secret-key-123"
PORT=3001
```

### Frontend `.env.local`
```
NEXT_PUBLIC_API_URL=http://localhost:3001
API_KEY=dev-secret-key-123
```

---

## 8. Frontend — Next.js Dashboard

### Single page: `/` (app/page.tsx)

The dashboard is a **server component** that fetches data at request time using `fetch()` with the API key header. No client-side data fetching, no `useEffect`.

### Layout sections (top to bottom)

#### Header bar
- Title: "Trading Dashboard"
- Subtitle: portfolio name + owner name

#### Portfolio summary row (3 stat cards)
- Total portfolio value (cash + positions)
- Available cash
- Total unrealized P&L (sum of all positions' unrealizedPnl, colored green if positive, red if negative)

#### Positions table
Columns: Symbol | Type | Qty | Avg Cost | Current Price | Market Value | Unrealized P&L | P&L %

- P&L and P&L % cells: green text if positive, red if negative
- Use Tailwind for all styling

#### Trade history table
Columns: Date | Symbol | Type | Qty | Price | Total

- BUY rows: blue badge for type
- SELL rows: amber badge for type

### Styling rules
- Use Tailwind utility classes only — no custom CSS files
- Clean, minimal table design with `divide-y` borders
- Dark header bar (`bg-gray-900 text-white`)
- White card surfaces with `shadow-sm border`
- No chart libraries — numbers only

---

## 9. Docker Compose

`docker-compose.yml` at project root:

```yaml
services:
  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
      POSTGRES_DB: trading_db
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

volumes:
  postgres_data:
```

---

## 10. Project Structure (monorepo)

```
trading-dashboard/
  docker-compose.yml
  README.md
  backend/                    // NestJS
    src/
    prisma/
      schema.prisma
      seed.ts
      migrations/
    .env
    package.json
    tsconfig.json
  frontend/                   // Next.js
    app/
      page.tsx
      layout.tsx
    .env.local
    package.json
    tsconfig.json
```

---

## 11. Build Order for Claude Code

Execute in this exact sequence — do not skip steps:

1. Create `docker-compose.yml` → run `docker compose up -d`
2. Scaffold NestJS backend with `nest new backend --package-manager pnpm`
3. Install backend deps: `prisma`, `@prisma/client`, `@nestjs/config`, `class-validator`, `class-transformer`, `decimal.js`
4. Write `prisma/schema.prisma` → run `pnpm prisma migrate dev --name init`
5. Write `prisma/seed.ts` → run `pnpm prisma db seed`
6. Verify schema in DBeaver (connect to localhost:5432, trading_db)
7. Implement `PrismaModule` + `PrismaService`
8. Implement `AssetsModule` → test `GET /assets`
9. Implement `PortfolioModule` with P&L calculation → test `GET /portfolio` and `GET /portfolio/positions`
10. Implement `TradesModule` → test `GET /trades`
11. Add `PrismaExceptionFilter` globally
12. Add `ApiKeyGuard` globally
13. Scaffold Next.js frontend with `pnpm create next-app frontend`
14. Build dashboard page as server component
15. Smoke test full flow end-to-end

---

## 12. Quality Checklist (Claude Code must verify before done)

- [ ] No `any` types in TypeScript anywhere
- [ ] No `process.env` direct access — only `ConfigService`
- [ ] No `Float` in Prisma schema — only `Decimal`
- [ ] All P&L math uses `decimal.js` — not JS number arithmetic
- [ ] `PrismaExceptionFilter` is registered globally
- [ ] `ApiKeyGuard` is registered globally via `APP_GUARD`
- [ ] All Prisma queries are in service files, never in controllers
- [ ] Seed data runs cleanly with `pnpm prisma db seed`
- [ ] All 4 API endpoints return correct shapes
- [ ] Frontend fetches data server-side (no `useEffect`, no client fetch)
- [ ] `docker compose up -d` starts Postgres with no errors

---

## 13. CLAUDE.md (place at repo root)

Claude Code must create a `CLAUDE.md` file at the root with these project conventions:

```markdown
# CLAUDE.md — Project Conventions

## Stack
- Backend: NestJS + Prisma + PostgreSQL
- Frontend: Next.js 14 App Router
- All TypeScript, strict mode

## Rules
- Never use `any` type
- Never use `Float` in Prisma — always `Decimal`
- Never access `process.env` directly — use `ConfigService`
- Never put business logic or Prisma calls in controllers
- Always use `decimal.js` for financial arithmetic
- All monetary values formatted to 2 decimal places for display

## Naming
- Files: kebab-case
- Classes: PascalCase
- Variables/functions: camelCase
- DB tables: snake_case (via @@map)
- Env vars: SCREAMING_SNAKE_CASE

## Prisma
- Run `pnpm prisma migrate dev` after every schema change
- Never edit migration files manually
- Seed file: prisma/seed.ts

## Git
- Commit after each module is working
- Commit message format: `feat(module): description`
```

---

*End of requirements document.*
