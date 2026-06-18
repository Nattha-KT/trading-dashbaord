---
name: trading-dashboard-architecture-rules
description: Hard architectural rules for the trading dashboard backend — enforced by hooks and checklist. Reference material for all agents.
metadata:
  type: reference
---

These constraints are load-bearing — violating any one breaks the workshop's educational
intent or causes real financial calculation bugs.

## Hard Rules

| Rule | Scope | Reason |
|---|---|---|
| No `any` type | Everywhere | TypeScript strict mode is the point |
| No `process.env` — use `ConfigService` | Backend only | NestJS config best practice |
| No Prisma calls in controllers | Backend | Enforces service-layer separation |
| No `Float` in Prisma schema | Schema | `Float` loses precision on financial values |
| Use `decimal.js` for all financial math | Backend services | Floating-point arithmetic is wrong for money |
| `PrismaModule` global, imported once | Backend | Avoids duplicate DB connections |
| All responses use DTOs, not raw Prisma objects | Backend | Prevents leaking DB internals |
| Server component only, no `useEffect` | Frontend | Next.js 14 App Router best practice |
| `API_KEY` server-only (not `NEXT_PUBLIC_`) | Frontend | Keeps the key off the client bundle |

## Grep verification commands

```bash
# Run these before approving any PR or marking a task complete
grep -rn ": any" backend/src                        # must return nothing
grep -rn "process\.env" backend/src                  # must return nothing
grep -n "Float" backend/prisma/schema.prisma          # must return nothing
grep -n "useEffect\|useState" frontend/app/page.tsx   # must return nothing
grep -rn "this\.prisma" backend/src --include="*.controller.ts"  # must return nothing
```

[[trading-dashboard-project-context]]
