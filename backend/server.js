/**
 * Urbania — Municipality Guide Local Backend Server
 *
 * Uses Node.js built-in modules only (http, crypto, fs, path) so it starts
 * instantly without external npm dependencies.
 *
 * Security features:
 * - Passwords are NEVER stored in plain text (salted scrypt hashes + timingSafeEqual).
 * - Sessions use HMAC-SHA256 signed bearer tokens with expiry + server-side revocation.
 * - Password reset codes are 6-digit single-use codes stored hashed with a 15-min TTL.
 * - CORS enabled for Flutter Web / mobile clients.
 */

const http = require('http');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const PORT = Number(process.env.PORT || 3000);
const HOST = process.env.HOST || '0.0.0.0';
const DATA_DIR = path.join(__dirname, 'data');
const DB_FILE = path.join(DATA_DIR, 'urbania_db.json');
const SECRET_FILE = path.join(DATA_DIR, '.token_secret');
const TOKEN_TTL_MS = 7 * 24 * 60 * 60 * 1000; // 7 days
const RESET_CODE_TTL_MS = 15 * 60 * 1000; // 15 minutes
const DEV_SHOW_RESET_CODE = process.env.DEV_SHOW_RESET_CODE !== 'false';

fs.mkdirSync(DATA_DIR, { recursive: true });

function loadOrCreateSecret() {
  if (fs.existsSync(SECRET_FILE)) {
    const existing = fs.readFileSync(SECRET_FILE, 'utf8').trim();
    if (existing.length >= 32) return existing;
  }
  const secret = crypto.randomBytes(48).toString('hex');
  fs.writeFileSync(SECRET_FILE, secret, { mode: 0o600 });
  return secret;
}

const TOKEN_SECRET = process.env.TOKEN_SECRET || loadOrCreateSecret();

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

function verifyToken(token, db) {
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

  let payload;
  try {
    payload = JSON.parse(Buffer.from(encoded, 'base64url').toString('utf8'));
  } catch {
    return null;
  }

  if (!payload || !payload.sub || !payload.exp || Date.now() > payload.exp) {
    return null;
  }

  const user = db.users.find((u) => u.id === payload.sub);
  if (!user) return null;

  // Reject tokens issued before logout/password reset revocation
  if (payload.jti && (db.revokedJtis || []).includes(payload.jti)) {
    return null;
  }
  if (user.tokensInvalidBefore && payload.iat < user.tokensInvalidBefore) {
    return null;
  }

  return { payload, user };
}

function loadDb() {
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
      console.warn('[urbania-backend] Corrupt DB detected, re-initializing.');
    }
  }

  // Ensure default demo account exists (stored as salted scrypt hash only)
  const demoEmail = 'demo@urbania.app';
  const hasDemo = db.users.some((u) => u.email.toLowerCase() === demoEmail);
  if (!hasDemo) {
    db.users.push({
      id: crypto.randomUUID(),
      fullName: 'Urbania Resident',
      email: demoEmail,
      mobileNumber: '+15550101234',
      passwordHash: hashPassword('Urbania123'),
      createdAt: new Date().toISOString(),
      tokensInvalidBefore: 0,
    });
    saveDb(db);
    console.log('[urbania-backend] Seeded default user: demo@urbania.app');
  }

  return db;
}

function saveDb(db) {
  // Trim very old revoked JTIs to keep the file compact
  if (db.revokedJtis.length > 500) {
    db.revokedJtis = db.revokedJtis.slice(-500);
  }
  const tmpFile = `${DB_FILE}.tmp`;
  fs.writeFileSync(tmpFile, JSON.stringify(db, null, 2), 'utf8');
  fs.renameSync(tmpFile, DB_FILE);
}

function sanitizeUser(user) {
  return {
    id: user.id,
    fullName: user.fullName,
    email: user.email,
    mobileNumber: user.mobileNumber,
    createdAt: user.createdAt,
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

function getBearerToken(req) {
  const auth = req.headers.authorization || '';
  if (!auth.toLowerCase().startsWith('bearer ')) return null;
  return auth.slice(7).trim();
}

const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

// Initialize database on startup
loadDb();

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
      return sendJson(res, 200, {
        status: 'ok',
        service: 'urbania-backend',
        version: '1.0.0',
        time: new Date().toISOString(),
      });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/register') {
      const body = await readJsonBody(req);
      const fullName = String(body.fullName || '').trim();
      const email = String(body.email || '').trim().toLowerCase();
      const mobileNumber = String(body.mobileNumber || '').trim();
      const password = String(body.password || '');

      if (fullName.length < 2) {
        return sendJson(res, 400, { error: 'Enter your full name.' });
      }
      if (!EMAIL_RE.test(email)) {
        return sendJson(res, 400, { error: 'Enter a valid email address.' });
      }
      const digits = mobileNumber.replace(/[^0-9]/g, '');
      if (digits.length < 7 || digits.length > 15) {
        return sendJson(res, 400, {
          error: 'Enter a valid mobile number (7–15 digits).',
        });
      }
      if (password.length < 6) {
        return sendJson(res, 400, {
          error: 'Password must be at least 6 characters.',
        });
      }

      const db = loadDb();
      if (db.users.some((u) => u.email.toLowerCase() === email)) {
        return sendJson(res, 409, {
          error: 'An account with this email already exists.',
        });
      }

      const newUser = {
        id: crypto.randomUUID(),
        fullName,
        email,
        mobileNumber,
        passwordHash: hashPassword(password),
        createdAt: new Date().toISOString(),
        tokensInvalidBefore: 0,
      };
      db.users.push(newUser);
      saveDb(db);

      const session = issueSession(newUser);
      return sendJson(res, 201, {
        ...session,
        user: sanitizeUser(newUser),
      });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/login') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      const password = String(body.password || '');

      if (!EMAIL_RE.test(email) || !password) {
        return sendJson(res, 400, {
          error: 'Enter both a valid email address and password.',
        });
      }

      const db = loadDb();
      const user = db.users.find((u) => u.email.toLowerCase() === email);
      if (!user || !verifyPassword(password, user.passwordHash)) {
        return sendJson(res, 401, {
          error: 'Invalid email or password. Please check your credentials.',
        });
      }

      const session = issueSession(user);
      return sendJson(res, 200, {
        ...session,
        user: sanitizeUser(user),
      });
    }

    if (req.method === 'GET' && urlPath === '/api/auth/me') {
      const db = loadDb();
      const verified = verifyToken(getBearerToken(req), db);
      if (!verified) {
        return sendJson(res, 401, { error: 'Session expired or invalid.' });
      }
      return sendJson(res, 200, { user: sanitizeUser(verified.user) });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/logout') {
      const db = loadDb();
      const verified = verifyToken(getBearerToken(req), db);
      if (verified && verified.payload.jti) {
        db.revokedJtis.push(verified.payload.jti);
        saveDb(db);
      }
      return sendJson(res, 200, { status: 'logged_out' });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/forgot-password') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      if (!EMAIL_RE.test(email)) {
        return sendJson(res, 400, { error: 'Enter a valid email address.' });
      }

      const db = loadDb();
      const user = db.users.find((u) => u.email.toLowerCase() === email);
      if (!user) {
        return sendJson(res, 200, {
          accountFound: false,
          message:
            'If an account exists for that email, a password reset code has been generated.',
        });
      }

      const resetCode = String(crypto.randomInt(100000, 999999));
      db.resetCodes[email] = {
        codeHash: hashValue(resetCode),
        expiresAt: Date.now() + RESET_CODE_TTL_MS,
      };
      saveDb(db);
      console.log(
        `[urbania-backend] Password reset code for ${email}: ${resetCode} (valid 15 min)`
      );

      return sendJson(res, 200, {
        accountFound: true,
        message:
          'Reset code generated on the local backend server (SMTP email is not configured).',
        ...(DEV_SHOW_RESET_CODE ? { devResetCode: resetCode } : {}),
      });
    }

    if (req.method === 'POST' && urlPath === '/api/auth/reset-password') {
      const body = await readJsonBody(req);
      const email = String(body.email || '').trim().toLowerCase();
      const resetCode = String(body.resetCode || '').trim();
      const newPassword = String(body.newPassword || '');

      if (!EMAIL_RE.test(email)) {
        return sendJson(res, 400, { error: 'Enter a valid email address.' });
      }
      if (!/^\d{6}$/.test(resetCode)) {
        return sendJson(res, 400, { error: 'Enter the 6-digit reset code.' });
      }
      if (newPassword.length < 6) {
        return sendJson(res, 400, {
          error: 'New password must be at least 6 characters.',
        });
      }

      const db = loadDb();
      const user = db.users.find((u) => u.email.toLowerCase() === email);
      const record = db.resetCodes[email];
      if (!user || !record || Date.now() > record.expiresAt) {
        return sendJson(res, 400, {
          error: 'Reset code is missing or expired. Request a new code.',
        });
      }
      if (!safeEqualHex(hashValue(resetCode), record.codeHash)) {
        return sendJson(res, 400, { error: 'Invalid reset code.' });
      }

      user.passwordHash = hashPassword(newPassword);
      user.tokensInvalidBefore = Date.now();
      delete db.resetCodes[email];
      saveDb(db);

      return sendJson(res, 200, {
        status: 'password_updated',
        message: 'Password updated successfully. You can now log in.',
      });
    }

    if (req.method === 'GET' && urlPath === '/api/user/data') {
      const db = loadDb();
      const verified = verifyToken(getBearerToken(req), db);
      if (!verified) {
        return sendJson(res, 401, { error: 'Session expired or invalid.' });
      }
      const data = db.userData[verified.user.id] || {
        bookmarkedIds: [],
        progressByProcedure: {},
        recentSearches: [],
        lastProcedureId: null,
      };
      return sendJson(res, 200, { data });
    }

    if (req.method === 'PUT' && urlPath === '/api/user/data') {
      const db = loadDb();
      const verified = verifyToken(getBearerToken(req), db);
      if (!verified) {
        return sendJson(res, 401, { error: 'Session expired or invalid.' });
      }
      const body = await readJsonBody(req);
      db.userData[verified.user.id] = {
        bookmarkedIds: Array.isArray(body.bookmarkedIds) ? body.bookmarkedIds : [],
        progressByProcedure:
          body.progressByProcedure && typeof body.progressByProcedure === 'object'
            ? body.progressByProcedure
            : {},
        recentSearches: Array.isArray(body.recentSearches) ? body.recentSearches : [],
        lastProcedureId: body.lastProcedureId || null,
        updatedAt: new Date().toISOString(),
      };
      saveDb(db);
      return sendJson(res, 200, { status: 'saved' });
    }

    return sendJson(res, 404, { error: 'Not found' });
  } catch (err) {
    return sendJson(res, 400, { error: err.message || 'Bad request' });
  }
});

server.listen(PORT, HOST, () => {
  console.log(`Urbania backend server running at http://${HOST}:${PORT}`);
  console.log(`Health check: http://127.0.0.1:${PORT}/api/health`);
  console.log(`Database file: ${DB_FILE}`);
});
