---
name: nextjs-frontend
description: >
  Build and extend the Next.js 14 App Router frontend for this trading dashboard.
  Use this skill whenever working on the frontend/ directory, app/page.tsx, layout,
  Tailwind styling, or server-side data fetching. Also triggers for: "update the dashboard",
  "fix the UI", "add a column", "change the styling", "the page looks wrong", or any
  mention of components, tables, cards, or the dashboard display.
---

# Next.js Frontend Skill — Trading Dashboard

## Core Principle

The dashboard is a **single server component** (`app/page.tsx`). All data is fetched
server-side at request time. There is no client-side state, no `useEffect`, no `useState`,
no `SWR`, no React Query. This keeps the implementation simple and correct.

## File Structure

```
frontend/
  app/
    layout.tsx     ← Root layout, sets html/body, imports globals.css
    page.tsx       ← Entire dashboard (server component)
  .env.local       ← NEXT_PUBLIC_API_URL + API_KEY
```

## Data Fetching Pattern

Fetch all data at the top of `page.tsx` using native `fetch()` with the API key.

```typescript
// app/page.tsx — no directive needed; server component is the default in App Router.
// 'use server' is for Server Actions only, not for server components.
import type { PortfolioDto, PositionDto, TradeDto } from '@/types';

const API_URL = process.env.NEXT_PUBLIC_API_URL!;
const API_KEY = process.env.API_KEY!;

const headers = { 'x-api-key': API_KEY };

async function getData() {
  const [portfolio, positions, trades] = await Promise.all([
    fetch(`${API_URL}/portfolio`, { headers }).then(r => r.json() as Promise<PortfolioDto>),
    fetch(`${API_URL}/portfolio/positions`, { headers }).then(r => r.json() as Promise<PositionDto[]>),
    fetch(`${API_URL}/trades`, { headers }).then(r => r.json() as Promise<TradeDto[]>),
  ]);
  return { portfolio, positions, trades };
}

export default async function DashboardPage() {
  const { portfolio, positions, trades } = await getData();
  return ( /* JSX */ );
}
```

Note: `API_KEY` (without `NEXT_PUBLIC_`) is server-only — safe to use in server components.
`NEXT_PUBLIC_API_URL` is exposed to the browser but only used server-side here.

## Layout Sections (top to bottom)

### 1. Header Bar
```tsx
<header className="bg-gray-900 text-white px-6 py-4">
  <h1 className="text-xl font-semibold">Trading Dashboard</h1>
  <p className="text-gray-400 text-sm">{portfolio.name} · {portfolio.owner.name}</p>
</header>
```

### 2. Portfolio Summary Cards (3 cards)
```tsx
<div className="grid grid-cols-3 gap-4 p-6">
  <StatCard label="Total Value" value={`$${formatMoney(portfolio.totalValue)}`} />
  <StatCard label="Available Cash" value={`$${formatMoney(portfolio.cash)}`} />
  <StatCard
    label="Unrealized P&L"
    value={`$${formatMoney(totalPnl)}`}
    positive={parseFloat(totalPnl) >= 0}
  />
</div>
```

StatCard is a simple inline component (no separate file needed at this scale):
```tsx
function StatCard({ label, value, positive }: { label: string; value: string; positive?: boolean }) {
  return (
    <div className="bg-white border shadow-sm rounded-lg p-4">
      <p className="text-sm text-gray-500">{label}</p>
      <p className={`text-2xl font-bold mt-1 ${
        positive === undefined ? 'text-gray-900' :
        positive ? 'text-green-600' : 'text-red-600'
      }`}>{value}</p>
    </div>
  );
}
```

### 3. Positions Table
Columns: Symbol | Type | Qty | Avg Cost | Current Price | Market Value | Unrealized P&L | P&L %

```tsx
<table className="w-full text-sm divide-y divide-gray-200">
  <thead className="bg-gray-50">
    <tr>
      {['Symbol','Type','Qty','Avg Cost','Current Price','Market Value','Unrealized P&L','P&L %']
        .map(h => <th key={h} className="px-4 py-3 text-left font-medium text-gray-500">{h}</th>)}
    </tr>
  </thead>
  <tbody className="divide-y divide-gray-200">
    {positions.map(p => (
      <tr key={p.id}>
        <td className="px-4 py-3 font-medium">{p.symbol}</td>
        <td className="px-4 py-3 text-gray-500">{p.assetType}</td>
        <td className="px-4 py-3">{p.quantity}</td>
        <td className="px-4 py-3">${formatMoney(p.averageCost)}</td>
        <td className="px-4 py-3">${formatMoney(p.currentPrice)}</td>
        <td className="px-4 py-3">${formatMoney(p.marketValue)}</td>
        <td className={`px-4 py-3 font-medium ${pnlClass(p.unrealizedPnl)}`}>
          ${formatMoney(p.unrealizedPnl)}
        </td>
        <td className={`px-4 py-3 font-medium ${pnlClass(p.unrealizedPnlPct)}`}>
          {p.unrealizedPnlPct}%
        </td>
      </tr>
    ))}
  </tbody>
</table>
```

### 4. Trade History Table
Columns: Date | Symbol | Type | Qty | Price | Total

- BUY badge: `bg-blue-100 text-blue-700`
- SELL badge: `bg-amber-100 text-amber-700`

```tsx
<td className="px-4 py-3">
  <span className={`px-2 py-0.5 rounded text-xs font-medium ${
    trade.tradeType === 'BUY' ? 'bg-blue-100 text-blue-700' : 'bg-amber-100 text-amber-700'
  }`}>{trade.tradeType}</span>
</td>
```

## Helper Functions

```typescript
function formatMoney(value: string | number): string {
  return parseFloat(String(value)).toLocaleString('en-US', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
}

function pnlClass(value: string): string {
  return parseFloat(value) >= 0 ? 'text-green-600' : 'text-red-600';
}

function formatDate(iso: string): string {
  return new Date(iso).toLocaleDateString('en-US', {
    year: 'numeric', month: 'short', day: 'numeric',
  });
}
```

## Styling Rules

- Tailwind utility classes only — no `style={}` objects, no CSS files beyond `globals.css`
- Dark header: `bg-gray-900 text-white`
- Card surfaces: `bg-white border shadow-sm rounded-lg`
- Table rows: `divide-y divide-gray-200`
- Section wrappers: `p-6` padding

## Quality Checklist (before marking frontend done)

- [ ] No `useEffect`, no `useState`, no client-side fetching
- [ ] `API_KEY` env var used server-side only (not `NEXT_PUBLIC_API_KEY`)
- [ ] P&L values colored green/red correctly
- [ ] BUY badge blue, SELL badge amber
- [ ] `pnpm build` passes (no TS errors)
- [ ] Page loads data correctly at `http://localhost:3000`
