# CVMU Gyanotsav 5.0

Dedicated event website for CVMU Gyanotsav, built with React, Vite and Tailwind CSS. Registration and pass operations are handled by the existing EntryGo platform; this repository does not create a second registration database.

## Local development

```bash
npm install
cp .env.example .env.local
npm run dev
```

## Environment

- `VITE_ENTRYGO_URL` — EntryGo public URL (defaults to https://entrygo.live)
- `VITE_SUPABASE_URL` — existing EntryGo Supabase project URL
- `VITE_SUPABASE_ANON_KEY` — publishable/anon key for public read-only content only

Never put a Supabase service-role key in browser environment variables.

## Deployment

Deploy the Vite app to Vercel. Add the subdomain `gyanotsav.shahdhairyah.in` to the Vercel project and configure its DNS CNAME as instructed by Vercel.
