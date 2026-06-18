# /status — Project Status Check

Run a quick health check on the trading dashboard project.

## Steps

1. Check Docker: `docker compose ps` — confirm postgres is running
2. Check backend: `curl -s -o /dev/null -w "%{http_code}" -H "x-api-key: dev-secret-key-123" http://localhost:3001/assets` — expect 200
3. Check frontend: `curl -s -o /dev/null -w "%{http_code}" http://localhost:3000` — expect 200
4. Check for violations:
   ```bash
   echo "=== any types ===" && grep -rn ": any" backend/src 2>/dev/null || echo "none"
   echo "=== process.env ===" && grep -rn "process\.env" backend/src 2>/dev/null || echo "none"
   echo "=== Float in schema ===" && grep -n "Float" backend/prisma/schema.prisma 2>/dev/null || echo "none"
   ```
5. Report: service status (up/down) + violation count (0 = good)
