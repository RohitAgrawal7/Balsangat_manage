# Bal Sangat API (Next.js)

Same API as `Backend/` (NestJS): same routes, same login, same Supabase tables.

The React website and Flutter app do not change. Point them at this server the same way (port 3000 locally).

## Run locally

```bash
cd Backend-next
npm install
npm run dev
```

It reads `Backend/.env` (database, login, CORS). Do not commit that file.

Check:

```bash
curl http://localhost:3000/api/health
```

Then start the website as before (`cd Website && npm run dev`). Vite still proxies `/api` to `http://localhost:3000`.

## Production

Set the same variables the Nest API used:

- `DATABASE_URL`
- `AUTH_USERNAME`
- `AUTH_PASSWORD`
- `AUTH_SECRET`
- `CORS_ORIGIN`
- `TYPEORM_SYNC` is not used (this server never changes the schema)
- `UPLOAD_PATH` if you store month files on disk
- `PORT` (Railway sets this)

```bash
npm ci
npm run build
npm start
```

Run either this server or the Nest server, not both, on the same port. They share one database.
