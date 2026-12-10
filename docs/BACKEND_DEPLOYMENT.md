# Backend Deployment Guide (Node.js + PostgreSQL)

The `backend/` service powers user accounts (Email/Password + GitHub OAuth), reviews, cloud-synced favorites/collections/preferences, the Admin Console, and the Daily GitHub Discovery worker.

## 1. Free-Tier Hosting Stack
- **Database:** [Neon](https://neon.tech) or [Supabase](https://supabase.com) PostgreSQL
- **API Host:** [Render](https://render.com), [Railway](https://railway.app), or [Fly.io](https://fly.io)
- **Daily Sync Trigger:** `.github/workflows/daily-discovery.yml` calls `POST /api/admin/sync` using `X-Sync-Secret` so discovery runs daily even on hosts that sleep between requests.

## 2. Environment Variables
Copy `backend/.env.example` to `.env` and configure:
- `DATABASE_URL` — PostgreSQL connection string (`DATABASE_SSL=true` for Neon/Render)
- `JWT_SECRET`, `JWT_REFRESH_SECRET` — 32+ character random strings
- `TOKEN_ENCRYPTION_KEY` — 64-char hex key for AES-256-GCM encryption of user GitHub OAuth tokens
- `GITHUB_TOKEN` — Optional GitHub PAT for 5,000 req/hour discovery sync rate limit
- `GITHUB_OAUTH_CLIENT_ID` & `GITHUB_OAUTH_CLIENT_SECRET` — From GitHub Developer Settings (Callback URL: `https://<your-api-domain>/api/auth/github/callback`)
- `MOBILE_OAUTH_REDIRECT_URI=kadakstore://auth/callback`
- `ADMIN_EMAILS` / `ADMIN_GITHUB_USERNAMES` — Comma-separated admin identities
- `SYNC_SECRET` — Secret shared with `.github/workflows/daily-discovery.yml`

## 3. Commands
```bash
cd backend
pnpm install
pnpm migrate   # applies schema.sql + seeds categories
pnpm sync      # runs initial GitHub discovery + curated catalog sync
pnpm start     # starts API server
```
