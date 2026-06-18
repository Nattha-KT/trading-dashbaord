---
name: nestjs-backend
description: >
  Build and extend the NestJS backend for this trading dashboard. Use this skill whenever
  working on backend modules (portfolio, trades, assets), Prisma services, guards, filters,
  DTOs, or any NestJS-specific patterns in the backend/ directory. Also triggers for:
  "add an endpoint", "fix the API", "update the service", "add a guard", "create a DTO",
  "write a filter", or any mention of controllers, services, or modules in the backend.
---

# NestJS Backend Skill — Trading Dashboard

## Architecture at a Glance

```
backend/src/
  app.module.ts              ← Root module, registers globals
  main.ts                    ← Bootstrap (port from ConfigService)
  prisma/
    prisma.module.ts         ← global: true, exported PrismaService
    prisma.service.ts        ← extends PrismaClient, onModuleInit/Destroy
  portfolio/
    portfolio.module.ts
    portfolio.controller.ts  ← HTTP only, no logic
    portfolio.service.ts     ← All P&L calculation here
    dto/portfolio-response.dto.ts
  trades/
    trades.module.ts
    trades.controller.ts
    trades.service.ts
  assets/
    assets.module.ts
    assets.controller.ts
    assets.service.ts
  common/
    filters/prisma-exception.filter.ts
    guards/api-key.guard.ts
```

## Non-Negotiable Rules

1. **No `any` types** — TypeScript strict mode throughout.
2. **No `process.env` access** — always `ConfigService` from `@nestjs/config`.
3. **No Prisma calls in controllers** — controllers delegate to services, period.
4. **Always use DTOs** — never return raw Prisma objects from endpoints.
5. **All monetary math uses `decimal.js`** — never JS native number arithmetic for financial values.
6. **`PrismaModule` is global** — import it once in `AppModule`, never re-import.

## Module Template

Every module follows this pattern:

```typescript
// foo.module.ts
@Module({
  controllers: [FooController],
  providers: [FooService],
})
export class FooModule {}
```

```typescript
// foo.controller.ts — single route
@Controller('foo')
export class FooController {
  constructor(private readonly fooService: FooService) {}

  @Get()
  findAll(): Promise<FooDto[]> {
    return this.fooService.findAll();
  }
}
```

For the portfolio module, which exposes **two routes** (`GET /portfolio` and
`GET /portfolio/positions`), use nested `@Get()` decorators on the same controller:

```typescript
// portfolio.controller.ts — two-route controller pattern
@Controller('portfolio')
export class PortfolioController {
  constructor(private readonly portfolioService: PortfolioService) {}

  @Get()
  getSummary(): Promise<PortfolioResponseDto> {
    return this.portfolioService.getSummary();
  }

  @Get('positions')
  getPositions(): Promise<PositionResponseDto[]> {
    return this.portfolioService.getPositions();
  }
}
```

```typescript
// foo.service.ts
@Injectable()
export class FooService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll(): Promise<FooDto[]> {
    const rows = await this.prisma.foo.findMany();
    return rows.map(this.toDto);
  }

  private toDto(row: Foo): FooDto { ... }
}
```

## P&L Calculation Pattern (decimal.js)

All financial arithmetic must use `decimal.js`. Never use `+`, `-`, `*`, `/` on monetary values.

```typescript
import Decimal from 'decimal.js';

// Market value
const marketValue = new Decimal(position.quantity).mul(position.asset.currentPrice);

// Unrealized P&L
const unrealizedPnl = marketValue.sub(
  new Decimal(position.quantity).mul(position.averageCost)
);

// P&L percentage
const unrealizedPnlPct = unrealizedPnl
  .div(new Decimal(position.quantity).mul(position.averageCost))
  .mul(100)
  .toDecimalPlaces(2);
```

## DTO Pattern

```typescript
export class PositionResponseDto {
  id: string;
  symbol: string;
  name: string;
  assetType: AssetType;
  quantity: string;        // Decimal serializes as string
  averageCost: string;
  currentPrice: string;
  marketValue: string;
  unrealizedPnl: string;
  unrealizedPnlPct: string;
}
```

Prisma `Decimal` fields serialize to strings in JSON — keep them as `string` in DTOs for consistency.

## PrismaExceptionFilter

```typescript
@Catch(PrismaClientKnownRequestError)
export class PrismaExceptionFilter implements ExceptionFilter {
  catch(exception: PrismaClientKnownRequestError, host: ArgumentsHost) {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();

    const statusMap: Record<string, number> = {
      P2002: 409,  // Unique constraint
      P2025: 404,  // Record not found
      P2003: 400,  // Foreign key constraint
    };

    const status = statusMap[exception.code] ?? 500;
    response.status(status).json({
      statusCode: status,
      message: this.userFriendlyMessage(exception.code),
    });
  }

  private userFriendlyMessage(code: string): string {
    const messages: Record<string, string> = {
      P2002: 'A record with this value already exists.',
      P2025: 'Record not found.',
      P2003: 'Related record not found.',
    };
    return messages[code] ?? 'An unexpected error occurred.';
  }
}
```

Register globally in `AppModule`:
```typescript
{ provide: APP_FILTER, useClass: PrismaExceptionFilter }
```

## ApiKeyGuard

```typescript
@Injectable()
export class ApiKeyGuard implements CanActivate {
  constructor(private config: ConfigService) {}

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<Request>();
    const key = request.headers['x-api-key'];
    return key === this.config.get<string>('API_KEY');
  }
}
```

Register globally in `AppModule`:
```typescript
{ provide: APP_GUARD, useClass: ApiKeyGuard }
```

## AppModule Template

```typescript
@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PrismaModule,
    AssetsModule,
    PortfolioModule,
    TradesModule,
  ],
  providers: [
    { provide: APP_FILTER, useClass: PrismaExceptionFilter },
    { provide: APP_GUARD, useClass: ApiKeyGuard },
  ],
})
export class AppModule {}
```

## Testing an Endpoint

```bash
# All requests need x-api-key header
curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/portfolio
curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/portfolio/positions
curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/trades
curl -H "x-api-key: dev-secret-key-123" http://localhost:3001/assets
```

## Quality Checklist (before marking backend done)

- [ ] No `any` type in any `.ts` file
- [ ] No `process.env` — only `this.config.get<T>('VAR')`
- [ ] All P&L math uses `decimal.js`
- [ ] `PrismaExceptionFilter` registered via `APP_FILTER`
- [ ] `ApiKeyGuard` registered via `APP_GUARD`
- [ ] All Prisma queries inside service files
- [ ] All endpoints return typed DTOs, not raw Prisma objects
- [ ] `pnpm build` passes with no TS errors
