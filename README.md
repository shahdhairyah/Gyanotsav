# CVMU Gyanotsav — Independent Event Platform

A standalone event-management platform for CVMU Gyanotsav. This repository is intentionally independent from EntryGo: no EntryGo source, database, APIs, authentication, payment flows or gate operations are used or modified.

## Platform modules

- Public event website and CMS-managed announcements
- Attendee registration, team registration and member management
- Registration review, automatic/manual approval and waitlists
- Pass categories, individual QR credentials and session entitlements
- Payment integration and reconciliation
- Attendee portal, staff portal and role-based admin dashboard
- QR gate scanning, session attendance and duplicate-scan protection
- Reports, exports, audit history and notification workflows

## Stack

- React + TypeScript + Vite
- Tailwind CSS-ready styling and Lucide icon system
- Supabase (dedicated Gyanotsav project: Auth, Postgres, Storage and Edge Functions)
- Vercel deployment at https://gyanotsav.shahdhairyah.in

## Database

SQL migrations are in `supabase/migrations/`. Apply them only after creating the dedicated Gyanotsav Supabase project. The schema is separate from EntryGo. Registration, approval, pass issuance and gate-scan RPCs are defined in the workflow migration. Payment-provider checkout and webhook secrets must be configured server-side before paid registration can be enabled.

## Local development

```bash
npm install
cp .env.example .env.local
npm run dev
```

## Environment

- `VITE_SUPABASE_URL` — dedicated Gyanotsav Supabase project URL
- `VITE_SUPABASE_ANON_KEY` — Gyanotsav publishable/anon key

Never expose a Supabase secret or service-role key in browser code. Privileged operations must run in Edge Functions with server-side secrets.

## Deployment

Deploy the Vite app to Vercel. Add `gyanotsav.shahdhairyah.in` as a domain in the Vercel project and configure the DNS record exactly as Vercel instructs. DNS and deployment are separate from the GitHub source repository.
