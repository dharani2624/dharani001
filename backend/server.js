/**
 * Urbania — Municipality Guide Production Backend Server (Render + PostgreSQL)
 *
 * Storage:
 * - When DATABASE_URL is set (Render + Neon/Supabase Postgres): uses persistent PostgreSQL.
 *   Automatically creates tables and seeds the default demo account if missing.
 * - When DATABASE_URL is NOT set (local offline testing): falls back to backend/data/urbania_db.json.
 *
 * Security:
 * - Passwords are NEVER stored in plain text (salted scrypt hashes + timingSafeEqual).
 * - Sessions use HMAC-SHA256 signed bearer tokens with expiry and server-side revocation.
 * - Password reset codes are 6-digit single-use codes stored hashed with a 15-min TTL.
 * - CORS enabled for Flutter Web / mobile clients.
 */

const http = require('http');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const PORT = Number(process.env.PORT || 3000);
const HOST = process.env.HOST || '0.0.0.0';
const DATABASE_URL = process.env.DATABASE_URL || '';
const USE_POSTGRES = Boolean(DATABASE_URL);
const DATA_DIR = path.join(__dirname, 'data');
const DB_FILE = path.join(DATA_DIR, 'urbania_db.json');
const SECRET_FILE = path.join(DATA_DIR, '.token_secret');
const TOKEN_TTL_MS = 7 * 24 * 60 * 60 * 1000; // 7 days
const RESET_CODE_TTL_MS = 15 * 60 * 1000; // 15 minutes
const DEV_SHOW_RESET_CODE = process.env.DEV_SHOW_RESET_CODE === 'true';

let pool = null;
if (USE_POSTGRES) {
  const { Pool } = require('pg');
  const needsSsl =
    DATABASE_URL.includes('neon.tech') ||
    DATABASE_URL.includes('supabase.co') ||
    DATABASE_URL.includes('render.com') ||
    process.env.PGSSLMODE === 'require' ||
    process.env.NODE_ENV === 'production';
  pool = new Pool({
    connectionString: DATABASE_URL,
    ssl: needsSsl ? { rejectUnauthorized: false } : false,
  });
}

function loadOrCreateSecret() {
  if (process.env.TOKEN_SECRET && process.env.TOKEN_SECRET.length >= 16) {
    return process.env.TOKEN_SECRET;
  }
  fs.mkdirSync(DATA_DIR, { recursive: true });
  if (fs.existsSync(SECRET_FILE)) {
    const existing = fs.readFileSync(SECRET_FILE, 'utf8').trim();
    if (existing.length >= 32) return existing;
  }
  const secret = crypto.randomBytes(48).toString('hex');
  fs.writeFileSync(SECRET_FILE, secret, { mode: 0o600 });
  return secret;
}

const TOKEN_SECRET = loadOrCreateSecret();

function hashPassword(password, salt = crypto.randomBytes(16).toString('hex')) {
  const derived = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${derived}`;
}

function verifyPassword(password, storedHash) {
  if (!storedHash || !storedHash.includes(':')) return false;
  const [salt, expectedHex] = storedHash.split(':');
  const actualBuf = crypto.scryptSync(password, salt, 64);
  const expectedBuf = Buffer.from(expectedHex, 'hex');
  if (actualBuf.length !== expectedBuf.length) return false;
  return crypto.timingSafeEqual(actualBuf, expectedBuf);
}

function hashValue(value) {
  return crypto.createHash('sha256').update(String(value)).digest('hex');
}

function safeEqualHex(a, b) {
  const bufA = Buffer.from(String(a), 'hex');
  const bufB = Buffer.from(String(b), 'hex');
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

function signToken(payload) {
  const encoded = Buffer.from(JSON.stringify(payload), 'utf8').toString('base64url');
  const sig = crypto
    .createHmac('sha256', TOKEN_SECRET)
    .update(encoded)
    .digest('base64url');
  return `${encoded}.${sig}`;
}

function decodeAndCheckSignature(token) {
  if (!token || !token.includes('.')) return null;
  const [encoded, sig] = token.split('.');
  const expectedSig = crypto
    .createHmac('sha256', TOKEN_SECRET)
    .update(encoded)
    .digest('base64url');

  const sigBuf = Buffer.from(sig);
  const expBuf = Buffer.from(expectedSig);
  if (sigBuf.length !== expBuf.length || !crypto.timingSafeEqual(sigBuf, expBuf)) {
    return null;
  }

  try {
    const payload = JSON.parse(Buffer.from(encoded, 'base64url').toString('utf8'));
    if (!payload || !payload.sub || !payload.exp || Date.now() > payload.exp) {
      return null;
    }
    return payload;
  } catch {
    return null;
  }
}

function sanitizeUser(user) {
  return {
    id: user.id,
    fullName: user.fullName || user.full_name,
    email: user.email,
    mobileNumber: user.mobileNumber || user.mobile_number,
    createdAt: user.createdAt || user.created_at,
  };
}

function issueSession(user) {
  const now = Date.now();
  const payload = {
    sub: user.id,
    email: user.email,
    jti: crypto.randomUUID(),
    iat: now,
    exp: now + TOKEN_TTL_MS,
  };
  return {
    token: signToken(payload),
    expiresAt: new Date(payload.exp).toISOString(),
  };
}

// ============================================================
// JSON file fallback (used only when DATABASE_URL is not set)
// ============================================================
function loadJsonDb() {
  fs.mkdirSync(DATA_DIR, { recursive: true });
  let db = { users: [], userData: {}, resetCodes: {}, revokedJtis: [] };
  if (fs.existsSync(DB_FILE)) {
    try {
      const parsed = JSON.parse(fs.readFileSync(DB_FILE, 'utf8'));
      db = {
        users: Array.isArray(parsed.users) ? parsed.users : [],
        userData: parsed.userData && typeof parsed.userData === 'object' ? parsed.userData : {},
        resetCodes: parsed.resetCodes && typeof parsed.resetCodes === 'object' ? parsed.resetCodes : {},
        revokedJtis: Array.isArray(parsed.revokedJtis) ? parsed.revokedJtis : [],
      };
    } catch {
      console.warn('[urbania-backend] Corrupt JSON DB, re-initializing.');
    }
  }
  return db;
}

function saveJsonDb(db) {
  if (db.revokedJtis.length > 500) {
    db.revokedJtis = db.revokedJtis.slice(-500);
  }
  const tmpFile = `${DB_FILE}.tmp`;
  fs.writeFileSync(tmpFile, JSON.stringify(db, null, 2), 'utf8');
  fs.renameSync(tmpFile, DB_FILE);
}

// ============================================================
// Unified storage adapter (PostgreSQL in prod, JSON locally)
// ============================================================
async function initStorage() {
  const demoEmail = 'demo@urbania.app';

  if (USE_POSTGRES) {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        mobile_number TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        tokens_invalid_before BIGINT NOT NULL DEFAULT 0
      );
      CREATE TABLE IF NOT EXISTS user_data (
        user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        data JSONB NOT NULL DEFAULT '{}'::jsonb,
        updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );
      CREATE TABLE IF NOT EXISTS reset_codes (
        email TEXT PRIMARY KEY,
        code_hash TEXT NOT NULL,
        expires_at BIGINT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS revoked_tokens (
        jti TEXT PRIMARY KEY,
        revoked_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );
    `);

    const existing = await pool.query('SELECT id FROM users WHERE LOWER(email) = $1', [demoEmail]);
    if (existing.rowCount === 0) {
      await pool.query(
        `INSERT INTO users (id, full_name, email, mobile_number, password_hash, tokens_invalid_before)
         VALUES ($1, $2, $3, $4, $5, 0)`,
        [crypto.randomUUID(), 'Urbania Resident', demoEmail, '+15550101234', hashPassword('Urbania123')]
      );
      console.log('[urbania-backend] Seeded default PostgreSQL user: demo@urbania.app');
    }
    console.log('[urbania-backend] Storage: PostgreSQL (persistent)');
  } else {
    const db = loadJsonDb();
    if (!db.users.some((u) => u.email.toLowerCase() === demoEmail)) {
      db.users.push({
        id: crypto.randomUUID(),
        fullName: 'Urbania Resident',
        email: demoEmail,
        mobileNumber: '+15550101234',
        passwordHash: hashPassword('Urbania123'),
        createdAt: new Date().toISOString(),
        tokensInvalidBefore: 0,
      });
      saveJsonDb(db);
      console.log('[urbania-backend] Seeded default JSON user: demo@urbania.app');
    }
    console.log(`[urbania-backend] Storage: Local JSON (${DB_FILE})`);
  }
}

async function findUserByEmail(email) {
  const lower = email.toLowerCase();
  if (USE_POSTGRES) {
    const res = await pool.query('SELECT * FROM users WHERE LOWER(email) = $1 LIMIT 1', [lower]);
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return {
      id: r.id,
      fullName: r.full_name,
      email: r.email,
      mobileNumber: r.mobile_number,
      passwordHash: r.password_hash,
      createdAt: r.created_at,
      tokensInvalidBefore: Number(r.tokens_invalid_before || 0),
    };
  }
  const db = loadJsonDb();
  return db.users.find((u) => u.email.toLowerCase() === lower) || null;
}

async function findUserById(id) {
  if (USE_POSTGRES) {
    const res = await pool.query('SELECT * FROM users WHERE id = $1 LIMIT 1', [id]);
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return {
      id: r.id,
      fullName: r.full_name,
      email: r.email,
      mobileNumber: r.mobile_number,
      passwordHash: r.password_hash,
      createdAt: r.created_at,
      tokensInvalidBefore: Number(r.tokens_invalid_before || 0),
    };
  }
  const db = loadJsonDb();
  return db.users.find((u) => u.id === id) || null;
}

async function createUser({ fullName, email, mobileNumber, password }) {
  const newUser = {
    id: crypto.randomUUID(),
    fullName,
    email,
    mobileNumber,
    passwordHash: hashPassword(password),
    createdAt: new Date().toISOString(),
    tokensInvalidBefore: 0,
  };
  if (USE_POSTGRES) {
    await pool.query(
      `INSERT INTO users (id, full_name, email, mobile_number, password_hash, created_at, tokens_invalid_before)
       VALUES ($1, $2, $3, $4, $5, $6, 0)`,
      [newUser.id, newUser.fullName, newUser.email, newUser.mobileNumber, newUser.passwordHash, newUser.createdAt]
    );
    return newUser;
  }
  const db = loadJsonDb();
  db.users.push(newUser);
  saveJsonDb(db);
  return newUser;
}

async function verifyBearerSession(req) {
  const auth = req.headers.authorization || '';
  if (!auth.toLowerCase().startsWith('bearer ')) return null;
  const token = auth.slice(7).trim();
  const payload = decodeAndCheckSignature(token);
  if (!payload) return null;

  const user = await findUserById(payload.sub);
  if (!user) return null;
  if (user.tokensInvalidBefore && payload.iat < user.tokensInvalidBefore) return null;

  if (payload.jti) {
    if (USE_POSTGRES) {
      const rev = await pool.query('SELECT 1 FROM revoked_tokens WHERE jti = $1', [payload.jti]);
      if (rev.rowCount > 0) return null;
    } else {
      const db = loadJsonDb();
      if ((db.revokedJtis || []).includes(payload.jti)) return null;
    }
  }
  return { payload, user };
}

async function revokeJti(jti) {
  if (!jti) return;
  if (USE_POSTGRES) {
    await pool.query(
      'INSERT INTO revoked_tokens (jti) VALUES ($1) ON CONFLICT (jti) DO NOTHING',
      [jti]
    );
    return;
  }
  const db = loadJsonDb();
  db.revokedJtis.push(jti);
  saveJsonDb(db);
}

async function saveResetCode(email, codeHash, expiresAt) {
  const lower = email.toLowerCase();
  if (USE_POSTGRES) {
    await pool.query(
      `INSERT INTO reset_codes (email, code_hash, expires_at)
       VALUES ($1, $2, $3)
       ON CONFLICT (email) DO UPDATE SET code_hash = $2, expires_at = $3`,
      [lower, codeHash, expiresAt]
    );
    return;
  }
  const db = loadJsonDb();
  db.resetCodes[lower] = { codeHash, expiresAt };
  saveJsonDb(db);
}

async function getResetCode(email) {
  const lower = email.toLowerCase();
  if (USE_POSTGRES) {
    const res = await pool.query('SELECT * FROM reset_codes WHERE email = $1', [lower]);
    if (res.rowCount === 0) return null;
    return {
      codeHash: res.rows[0].code_hash,
      expiresAt: Number(res.rows[0].expires_at),
    };
  }
  const db = loadJsonDb();
  return db.resetCodes[lower] || null;
}

async function updatePasswordAndClearReset(userId, email, newPassword) {
  const lower = email.toLowerCase();
  const newHash = hashPassword(newPassword);
  const now = Date.now();
  if (USE_POSTGRES) {
    await pool.query(
      'UPDATE users SET password_hash = $1, tokens_invalid_before = $2 WHERE id = $3',
      [newHash, now, userId]
    );
    await pool.query('DELETE FROM reset_codes WHERE email = $1', [lower]);
    return;
  }
  const db = loadJsonDb();
  const user = db.users.find((u) => u.id === userId);
  if (user) {
    user.passwordHash = newHash;
    user.tokensInvalidBefore = now;
  }
  delete db.resetCodes[lower];
  saveJsonDb(db);
}

async function getUserData(userId) {
  const empty = {
    bookmarkedIds: [],
    progressByProcedure: {},
    recentSearches: [],
    lastProcedureId: null,
  };
  if (USE_POSTGRES) {
    const res = await pool.query('SELECT data FROM user_data WHERE user_id = $1', [userId]);
    if (res.rowCount === 0) return empty;
    return { ...empty, ...(res.rows[0].data || {}) };
  }
  const db = loadJsonDb();
  return db.userData[userId] || empty;
}

async function putUserData(userId, data) {
  const clean = {
    bookmarkedIds: Array.isArray(data.bookmarkedIds) ? data.bookmarkedIds : [],
    progressByProcedure:
      data.progressByProcedure && typeof data.progressByProcedure === 'object'
        ? data.progressByProcedure
        : {},
    recentSearches: Array.isArray(data.recentSearches) ? data.recentSearches : [],
    lastProcedureId: data.lastProcedureId || null,
    updatedAt: new Date().toISOString(),
  };
  if (USE_POSTGRES) {
    await pool.query(
      `INSERT INTO user_data (user_id, data, updated_at)
       VALUES ($1, $2::jsonb, NOW())
       ON CONFLICT (user_id) DO UPDATE SET data = $2::jsonb, updated_at = NOW()`,
      [userId, JSON.stringify(clean)]
    );
    return;
  }
  const db = loadJsonDb();
  db.userData[userId] = clean;
  saveJsonDb(db);
}

// ============================================================
// HTTP helpers & routes
// ============================================================
function sendJson(res, statusCode, body) {
  const json = JSON.stringify(body);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(json),
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Cache-Control': 'no-store',
  });
  res.end(json);
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > 1024 * 1024) {
        reject(new Error('Payload too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (chunks.length === 0) return resolve({});
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString('utf8')));
      } catch {
        reject(new Error('Invalid JSON body'));
      }
    });
    req.on('error', reject);
  });
}

const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    });
    return res.end();
  }

  const urlPath = (req.url || '/').split('?')[0];

  try {
    if (req.method === 'GET' && urlPath === '/api/health') {
      if (USE_POSTGRES) {
        await pool.query('SELECT 1');
      }
      return sendJson(res, 200, {
        status: 'ok',
        service: 'urbania-backend',
        version: '1.0.0',
        storage: USE_POSTGRES ? 'postgres' : 'json',
        time: new Date().toISOString(),
      });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/register') {
      const body = await readJsonBody(req);
      const fullName = String(body.fullName || '').trim();
      const email = String(body.email || '').trim().toLowerCase();
      const mobileNumber = String(body.mobileNumber || '').trim();
      const password = String(body.password || '');

      if (fullName.length < 2) return sendJson(res, 400, { error: 'Enter your full name.' });
      if (!EMAIL_RE.test(email)) return sendJson(res, 400, { error: 'Enter a valid email address.' });
      const digits = mobileNumber.replace(/[^0-9]/g, '');
      if (digits.length < 7 || digits.length > 15) {
        return sendJson(res, 400, { error: 'Enter a valid mobile number (7–15 digits).' });
      }
      if (password.length < 6) {
        return sendJson(res, 400, { error: 'Password must be at least 6 characters.' });
      }

      if (await findUserByEmail(email)) {
        return sendJson(res, 409, { error: 'An account with this email already exists.' });
      }

      const newUser = await createUser({ fullName, email, mobileNumber, password });
      const session = issueSession(newUser);
      return sendJson(res, 201, { ...session, user: sanitizeUser(newUser) });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/login') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      const password = String(body.password || '');

      if (!EMAIL_RE.test(email) || !password) {
        return sendJson(res, 400, { error: 'Enter both a valid email address and password.' });
      }

      const user = await findUserByEmail(email);
      if (!user || !verifyPassword(password, user.passwordHash)) {
        return sendJson(res, 401, {
          error: 'Invalid email or password. Please check your credentials.',
        });
      }

      const session = issueSession(user);
      return sendJson(res, 200, { ...session, user: sanitizeUser(user) });
    }

    if (req.method === 'GET' && urlPath === '/api/auth/me') {
      const verified = await verifyBearerSession(req);
      if (!verified) return sendJson(res, 401, { error: 'Session expired or invalid.' });
      return sendJson(res, 200, { user: sanitizeUser(verified.user) });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/logout') {
      const verified = await verifyBearerSession(req);
      if (verified) await revokeJti(verified.payload.jti);
      return sendJson(res, 200, { status: 'logged_out' });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/forgot-password') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      if (!EMAIL_RE.test(email)) return sendJson(res, 400, { error: 'Enter a valid email address.' });

      const user = await findUserByEmail(email);
      if (!user) {
        return sendJson(res, 200, {
          accountFound: false,
          message: 'If an account exists for that email, a password reset code has been generated.',
        });
      }

      const resetCode = String(crypto.randomInt(100000, 999999));
      await saveResetCode(email, hashValue(resetCode), Date.now() + RESET_CODE_TTL_MS);
      console.log(`[urbania-backend] Password reset code for ${email}: ${resetCode} (valid 15 min)`);

      return sendJson(res, 200, {
        accountFound: true,
        message: 'Reset code generated on the server.',
        ...(DEV_SHOW_RESET_CODE ? { devResetCode: resetCode } : {}),
      });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/reset-password') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      const resetCode = String(body.resetCode || '').trim();
      const newPassword = String(body.newPassword || '');

      if (!EMAIL_RE.test(email)) return sendJson(res, 400, { error: 'Enter a valid email address.' });
      if (!/^\d{6}$/.test(resetCode)) return sendJson(res, 400, { error: 'Enter the 6-digit reset code.' });
      if (newPassword.length < 6) {
        return sendJson(res, 400, { error: 'New password must be at least 6 characters.' });
      }

      const user = await findUserByEmail(email);
      const record = await getResetCode(email);
      if (!user || !record || Date.now() > record.expiresAt) {
        return sendJson(res, 400, { error: 'Reset code is missing or expired. Request a new code.' });
      }
      if (!safeEqualHex(hashValue(resetCode), record.codeHash)) {
        return sendJson(res, 400, { error: 'Invalid reset code.' });
      }

      await updatePasswordAndClearReset(user.id, email, newPassword);
      return sendJson(res, 200, {
        status: 'password_updated',
        message: 'Password updated successfully. You can now log in.',
      });
    }

    if (req.method === 'GET' && urlPath === '/api/user/data') {
      const verified = await verifyBearerSession(req);
      if (!verified) return sendJson(res, 401, { error: 'Session expired or invalid.' });
      return sendJson(res, 200, { data: await getUserData(verified.user.id) });
    }

    if (req.method === 'PUT' && urlPath === '/api/user/data') {
      const verified = await verifyBearerSession(req);
      if (!verified) return sendJson(res, 401, { error: 'Session expired or invalid.' });
      const body = await readJsonBody(req);
      await putUserData(verified.user.id, body);
      return sendJson(res, 200, { status: 'saved' });
    }

    return sendJson(res, 404, { error: 'Not found' });
  } catch (err) {
    console.error('[urbania-backend] Error:', err);
    return sendJson(res, 500, { error: err.message || 'Internal server error' });
  }
});

initStorage()
  .then(() => {
    server.listen(PORT, HOST, () => {
      console.log(`Urbania backend server running at http://${HOST}:${PORT}`);
      console.log(`Health check: http://127.0.0.1:${PORT}/api/health`);
    });
  })
  .catch((err) => {
    console.error('[urbania-backend] Startup failed:', err);
    process.exit(1);
  });
