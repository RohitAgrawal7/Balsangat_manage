# Student Management

Full-stack system for Sunday/session attendance, activities, student records, PDF reports, and month file uploads.

| Part | Folder | Stack |
|------|--------|--------|
| API | `Backend/` | NestJS + TypeORM + **Supabase Postgres** |
| Website | `Website/` | React + Vite + Tailwind |
| Mobile | `Mobile_app/` | Flutter (separate app) |

---

## Quick start (Website + Backend)

You need **two terminals**.

### Terminal 1 — Backend

```bash
cd Backend
cp .env.example .env
```

Edit `Backend/.env` and set at least:

```env
DATABASE_URL=postgresql://...@...pooler.supabase.com:5432/postgres?sslmode=require
CORS_ORIGIN=http://localhost:5173
TYPEORM_SYNC=false
```

Then:

```bash
npm install
npm run start:dev
```

Verify:

```bash
curl http://localhost:3000/api/health
```

### Terminal 2 — Website

```bash
cd Website
cp .env.example .env
npm install
npm run dev
```

Open **http://localhost:5173/**

---

## First-time Supabase setup

1. Create a project at [supabase.com](https://supabase.com).  
2. Copy the **pooler** connection string (encode `@` in the password as `%40`).  
3. Put it in `Backend/.env` as `DATABASE_URL`.  
4. Start the backend once (tables are created if you temporarily set `TYPEORM_SYNC=true`, then set it back to `false`).  
5. If you have old local SQLite data:

```bash
cd Backend
npm run migrate:sqlite-to-supabase
```

This copies **all** rows from `Backend/data/student-management.sqlite` into Supabase (students, sessions, attendance, activities, month_files).

---

## Documentation

| Doc | Contents |
|-----|----------|
| [Website/README.md](Website/README.md) | Frontend: full setup, env, pages, PDF, deploy, troubleshooting |
| [Backend/README.md](Backend/README.md) | API: env, production, health, migrate, endpoints |
| [Mobile_app/README.md](Mobile_app/README.md) | Flutter app notes |

---

## Architecture (local)

```
┌─────────────────────┐         ┌──────────────────────┐
│  Website :5173      │  /api   │  Backend :3000       │
│  React + Vite       │ ──────► │  NestJS              │
└─────────────────────┘  proxy  └──────────┬───────────┘
                                           │
                                           ▼
                                 ┌──────────────────────┐
                                 │  Supabase Postgres   │
                                 └──────────────────────┘
```

---

## Production overview

### Backend

```bash
cd Backend
npm ci
npm run build
NODE_ENV=production TYPEORM_SYNC=false npm run start:prod
```

Set on the host:

- `DATABASE_URL`
- `CORS_ORIGIN` = your frontend URL  
- `TYPEORM_SYNC=false`  
- Optional: `API_KEY` for write protection  

### Website

```bash
cd Website
cp .env.production.example .env.production
# VITE_API_URL=https://your-api-url
npm ci
npm run build
```

Deploy the `Website/dist/` folder to a static host.

Full steps: [Website/README.md](Website/README.md#11-production-build--deploy).

---

## Common issues

| Symptom | Cause | Fix |
|---------|--------|-----|
| Frontend blank / spinner forever | API not running or DB down | Start backend; open `/api/health`; refresh |
| `ECONNREFUSED` in Vite | Backend down | `cd Backend && npm run start:dev` |
| CORS error in browser | Wrong origin | Set `CORS_ORIGIN` to exact frontend URL |
| Empty students | Empty Supabase tables | Run migrate script or add data via UI |
| Prod site hits wrong API | Missing `VITE_API_URL` | Set it and rebuild frontend |

---

## License

Private / internal use unless otherwise noted.
# Balsangat_manage
