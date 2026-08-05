# Bal Sangat Management Sewa (Mobile)

Flutter app connected to the same NestJS backend as the Website.

## Features

- Login (same credentials as Website)
- Bearer token stored in `SharedPreferences`
- Loads live data via `GET /api/bootstrap`
- Attendance / activities / session topic sync to the API
- Sign out from the home AppBar menu
- PDF export (local)

## Run

```bash
cd Mobile_app
flutter pub get
flutter run
```

Default API:

`https://attendencebackend-production.up.railway.app`

Override:

```bash
flutter run --dart-define=API_BASE=https://your-backend.example.com
```

Optional API key (if Backend `API_KEY` is set):

```bash
flutter run --dart-define=API_KEY=your-key
```

## Auth

Uses `POST /api/auth/login` → stores `token`, `username`, `expiresAt`.  
All other requests send `Authorization: Bearer <token>`.

Same username/password as Website / Backend `AUTH_USERNAME` + `AUTH_PASSWORD`.
