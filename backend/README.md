# Urbania Backend Server

Local Node.js authentication and user-sync API for **Urbania – Municipality Guide** (uses Node.js built-ins only — no `npm install` needed).

## Start the Server

```powershell
cd C:\Template\Common-Template\backend
node server.js
```

Listens on `http://0.0.0.0:3000` (accessible on PC at `http://127.0.0.1:3000` and on phones on the same Wi-Fi via your PC's IPv4 address, e.g., `http://10.241.87.110:3000`).

## Endpoints

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/api/health` | Server health check |
| `POST` | `/api/auth/register` | Create user account (salted `scrypt` password hash) |
| `POST` | `/api/auth/login` | Verify credentials and return HMAC-SHA256 bearer token |
| `GET` | `/api/auth/me` | Verify active session token |
| `POST` | `/api/auth/logout` | Revoke active token |
| `POST` | `/api/auth/forgot-password` | Generate 6-digit single-use reset code (15-min TTL) |
| `POST` | `/api/auth/reset-password` | Verify reset code and update password hash |
| `GET` | `/api/user/data` | Fetch synced bookmarks, progress, notes & reminders |
| `PUT` | `/api/user/data` | Save bookmarks, progress, notes & reminders |

## Default Seeded Account
- Email: `demo@urbania.app`
- Password: `Urbania123` (stored in `data/urbania_db.json` as a salted `scrypt` hash only)
