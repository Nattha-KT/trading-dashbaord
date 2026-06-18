---
name: prisma-workflow
description: >
  Handle all Prisma schema, migration, and seed operations for this trading dashboard.
  Use this skill for any work involving schema.prisma, migrations, seed data, or Prisma
  Client usage patterns. Also triggers for: "update the schema", "add a migration",
  "re-seed the database", "prisma migrate", "prisma generate", "fix the seed",
  "add an index", or any mention of database models or Prisma relations.
---

# Prisma Workflow Skill — Trading Dashboard

## Schema Rules (non-negotiable)

| Rule | Detail |
|---|---|
| IDs | `String @id @default(uuid())` on every model |
| Monetary fields | `Decimal` — never `Float` |
| Timestamps | `DateTime @default(now())` |
| Status/type fields | Prisma `enum` |
| Foreign key indexes | `@@index([foreignKeyField])` on every FK |
| Table names | `@@map("snake_case_name")` on every model |
| Unique constraints | `@@unique([...])` for composite uniqueness |

## Migration Workflow

```bash
# After ANY schema change:
cd backend
pnpm prisma migrate dev --name <descriptive-name>
pnpm prisma generate          # regenerates the client

# Never edit migration files in prisma/migrations/ manually.
# If a migration needs to be redone, create a new one.
```

## Seed File Pattern (`prisma/seed.ts`)

```typescript
import { PrismaClient, AssetType, TradeType } from '@prisma/client';
import Decimal from 'decimal.js';

const prisma = new PrismaClient();

async function main() {
  // Always use upsert so the seed is idempotent (safe to re-run)
  const user = await prisma.user.upsert({
    where: { email: 'alex@demo.com' },
    update: {},
    create: {
      name: 'Alex Trader',
      email: 'alex@demo.com',
    },
  });

  const portfolio = await prisma.portfolio.upsert({
    where: { id: 'seed-portfolio-id' },
    update: {},
    create: {
      id: 'seed-portfolio-id',
      name: 'Main Portfolio',
      cash: new Decimal('85000.00'),
      userId: user.id,
    },
  });

  // ... upsert assets, positions, trades
}

main()
  .catch(console.error)
  .finally(() => prisma.$disconnect());
```

**Important:** Use `upsert` (not `create`) everywhere in the seed so `pnpm prisma db seed`
can be re-run safely without duplicate-key errors.

## package.json Seed Config

```json
{
  "prisma": {
    "seed": "ts-node --compiler-options {\"module\":\"CommonJS\"} prisma/seed.ts"
  }
}
```

Run: `pnpm prisma db seed`

## Seeded Data Reference

| Entity | Values |
|---|---|
| User | Alex Trader, alex@demo.com |
| Portfolio | Main Portfolio, cash: 85000.00 |
| Assets | AAPL 189.50 · TSLA 245.30 · BTC 67400.00 · ETH 3520.00 · SPY 524.10 |
| Positions | 50 AAPL @175 · 0.5 BTC @58000 · 20 SPY @510 |
| Trades | BUY 50 AAPL @175 · BUY 0.5 BTC @58000 · BUY 30 SPY @510 · SELL 10 SPY @518 · BUY 20 SPY @510 |

## PrismaService Pattern

```typescript
import { Injectable, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';

@Injectable()
export class PrismaService extends PrismaClient implements OnModuleInit, OnModuleDestroy {
  async onModuleInit() {
    await this.$connect();
  }

  async onModuleDestroy() {
    await this.$disconnect();
  }
}
```

## PrismaModule (global)

```typescript
import { Global, Module } from '@nestjs/common';
import { PrismaService } from './prisma.service';

@Global()
@Module({
  providers: [PrismaService],
  exports: [PrismaService],
})
export class PrismaModule {}
```

## Common Prisma Query Patterns

### Eager-load relations
```typescript
const portfolio = await this.prisma.portfolio.findFirst({
  include: {
    user: true,
    positions: {
      include: { asset: true },
    },
  },
});
```

### Sorted trade history
```typescript
const trades = await this.prisma.trade.findMany({
  include: { asset: true },
  orderBy: { executedAt: 'desc' },
});
```

## Troubleshooting

| Problem | Fix |
|---|---|
| Migration drift | `pnpm prisma migrate reset` (drops + recreates, re-seeds) |
| Client out of sync | `pnpm prisma generate` after schema change |
| Seed fails on duplicate | Ensure all `create` calls are `upsert` with a stable `where` clause |
| P2025 (not found) | Check seed ran; verify `portfolioId` in queries matches seeded value |
