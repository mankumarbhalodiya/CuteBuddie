const http = require('node:http');
const os = require('node:os');
const crypto = require('node:crypto');
const nodemailer = require('nodemailer');
const { pool, testConnection } = require('./db');

const PORT = parseInt(process.env.PORT || '5000', 10);
const AUTH_SECRET = process.env.AUTH_SECRET || (
  (process.env.NODE_ENV === 'production' || process.env.RENDER)
    ? (() => { throw new Error('FATAL: AUTH_SECRET environment variable must be set in production'); })()
    : 'cutebuddie_dev_secret_local_only'
);

function sendJson(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type,Accept,Authorization',
  });
  res.end(JSON.stringify(data));
}

function base64UrlEncode(input) {
  return Buffer.from(input).toString('base64url');
}

function signToken(payload, expiresInSeconds = 60 * 60 * 24 * 90) {
  const header = base64UrlEncode(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const exp = Math.floor(Date.now() / 1000) + expiresInSeconds;
  const body = base64UrlEncode(JSON.stringify({ ...payload, exp }));
  const sig = crypto
    .createHmac('sha256', AUTH_SECRET)
    .update(`${header}.${body}`)
    .digest('base64url');
  return `${header}.${body}.${sig}`;
}

function verifyToken(req) {
  const auth = req.headers.authorization || '';
  if (!auth.startsWith('Bearer ')) return null;
  const token = auth.slice(7).trim();
  const segments = token.split('.');
  if (segments.length !== 3) return null;

  const [header, body, sig] = segments;
  const expected = crypto
    .createHmac('sha256', AUTH_SECRET)
    .update(`${header}.${body}`)
    .digest('base64url');

  const sigBuf = Buffer.from(sig);
  const expBuf = Buffer.from(expected);
  if (sigBuf.length !== expBuf.length || !crypto.timingSafeEqual(sigBuf, expBuf)) {
    return null;
  }

  try {
    const payload = JSON.parse(Buffer.from(body, 'base64url').toString('utf8'));
    if (!payload.userId || (payload.exp && payload.exp < Math.floor(Date.now() / 1000))) {
      return null;
    }
    return payload;
  } catch {
    return null;
  }
}

async function ensureUsersTokenVersionColumn() {
  const [cols] = await pool.query('SHOW COLUMNS FROM users');
  const names = new Set(cols.map((c) => c.Field));
  if (!names.has('token_version')) {
    await pool.query('ALTER TABLE users ADD COLUMN token_version INT NOT NULL DEFAULT 1');
  }
  const [skillCols] = await pool.query('SHOW COLUMNS FROM skills');
  const skillNames = new Set(skillCols.map((c) => c.Field));
  if (!skillNames.has('created_by_user_id')) {
    await pool.query('ALTER TABLE skills ADD COLUMN created_by_user_id INT NULL');
  }
  const [arCols] = await pool.query('SHOW COLUMNS FROM assessment_results');
  const arNames = new Set(arCols.map((c) => c.Field));
  if (!arNames.has('details_json')) {
    await pool.query('ALTER TABLE assessment_results ADD COLUMN details_json TEXT NULL');
  }
}

const _rateBuckets = new Map();
function checkRateLimit(key, maxAttempts = 10, windowMs = 15 * 60 * 1000) {
  const now = Date.now();
  const entry = _rateBuckets.get(key);
  if (!entry || now > entry.resetAt) {
    _rateBuckets.set(key, { count: 1, resetAt: now + windowMs });
    return true;
  }
  if (entry.count >= maxAttempts) {
    return false;
  }
  entry.count += 1;
  return true;
}

function getClientIp(req) {
  return String(req.headers['x-forwarded-for'] || req.socket?.remoteAddress || 'unknown')
    .split(',')[0]
    .trim();
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(String(email || '').trim());
}

function validateUsername(name) {
  const trimmed = String(name || '').trim();
  return trimmed.length >= 2 && trimmed.length <= 80;
}

async function ensureUserSettingsColumns() {
  const [cols] = await pool.query('SHOW COLUMNS FROM user_settings');
  const names = new Set(cols.map((c) => c.Field));
  if (!names.has('user_role')) {
    await pool.query('ALTER TABLE user_settings ADD COLUMN user_role VARCHAR(60) NULL');
  }
  if (!names.has('interested_domain')) {
    await pool.query('ALTER TABLE user_settings ADD COLUMN interested_domain VARCHAR(80) NULL');
  }
  if (!names.has('notification_json')) {
    await pool.query('ALTER TABLE user_settings ADD COLUMN notification_json TEXT NULL');
  }
}

async function ensureSupportTicketsTable() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS support_tickets (
      id INT AUTO_INCREMENT PRIMARY KEY,
      user_id INT NULL,
      ticket_type VARCHAR(40) NOT NULL,
      category VARCHAR(80) NULL,
      user_email VARCHAR(160) NULL,
      user_name VARCHAR(120) NULL,
      message TEXT NOT NULL,
      recipient_email VARCHAR(160) NOT NULL DEFAULT 'manbhalodiya22@gmail.com',
      delivered_via_email BOOLEAN DEFAULT FALSE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
  `);
}

async function ensureAssessmentsColumns() {
  const [cols] = await pool.query('SHOW COLUMNS FROM assessments');
  const names = new Set(cols.map((c) => c.Field));
  if (!names.has('topic')) {
    await pool.query('ALTER TABLE assessments ADD COLUMN topic VARCHAR(120) NULL');
  }
  if (!names.has('explanation')) {
    await pool.query('ALTER TABLE assessments ADD COLUMN explanation TEXT NULL');
  }

  // Remove any duplicate (skill_id, question) rows automatically on startup
  await pool.query(`
    DELETE a1 FROM assessments a1
    INNER JOIN assessments a2
      ON a1.skill_id = a2.skill_id
     AND a1.question = a2.question
     AND a1.id > a2.id
  `);
}

async function ensurePasswordResetsTable() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS password_resets (
      id INT PRIMARY KEY AUTO_INCREMENT,
      user_id INT NOT NULL,
      token_hash VARCHAR(64) NOT NULL UNIQUE,
      expires_at DATETIME NOT NULL,
      used_at DATETIME NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  `);
}

async function ensureDailyPracticeTables() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS daily_practice_questions (
      id INT PRIMARY KEY AUTO_INCREMENT,
      subject_id INT NOT NULL,
      topic_title VARCHAR(160) NOT NULL,
      question_id INT NOT NULL,
      difficulty VARCHAR(24) NOT NULL,
      practice_date DATE NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE KEY uq_dp_subj_date_q (subject_id, practice_date, question_id),
      INDEX idx_dp_subj_date (subject_id, practice_date)
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS daily_question_attempts (
      id INT PRIMARY KEY AUTO_INCREMENT,
      user_id INT NOT NULL,
      subject_id INT NOT NULL,
      question_id INT NOT NULL,
      submitted_answer VARCHAR(255) NOT NULL,
      is_correct TINYINT(1) NOT NULL DEFAULT 0,
      practice_date DATE NOT NULL,
      attempted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE KEY uq_dqa_user_subj_date_q (user_id, subject_id, practice_date, question_id),
      INDEX idx_dqa_user_date (user_id, practice_date)
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS daily_practice_activity (
      id INT PRIMARY KEY AUTO_INCREMENT,
      user_id INT NOT NULL,
      activity_date DATE NOT NULL,
      total_attempts INT NOT NULL DEFAULT 0,
      correct_attempts INT NOT NULL DEFAULT 0,
      subjects_practised TEXT NULL,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      UNIQUE KEY uq_dpa_user_date (user_id, activity_date),
      INDEX idx_dpa_user_date (user_id, activity_date)
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS user_streaks (
      user_id INT PRIMARY KEY,
      current_streak INT NOT NULL DEFAULT 0,
      longest_streak INT NOT NULL DEFAULT 0,
      last_activity_date DATE NULL,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS user_achievement_badges (
      id INT PRIMARY KEY AUTO_INCREMENT,
      user_id INT NOT NULL,
      badge_type VARCHAR(40) NOT NULL,
      earned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE KEY uq_uab_user_badge (user_id, badge_type),
      INDEX idx_uab_user (user_id)
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS quiz_reports (
      id INT PRIMARY KEY AUTO_INCREMENT,
      user_id INT NOT NULL,
      skill_id INT NOT NULL,
      subject_name VARCHAR(160) NOT NULL,
      score_percentage INT NOT NULL DEFAULT 0,
      earned_points INT NOT NULL DEFAULT 0,
      total_points INT NOT NULL DEFAULT 0,
      level_name VARCHAR(40) NOT NULL DEFAULT 'Beginner',
      report_json LONGTEXT NOT NULL,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      UNIQUE KEY uq_qr_user_skill (user_id, skill_id),
      INDEX idx_qr_user (user_id)
    )
  `);
}

function toIsoDateOnly(val) {
  if (!val) return null;
  if (val instanceof Date) {
    return val.toISOString().slice(0, 10);
  }
  const s = String(val).trim();
  const match = s.match(/^(\d{4}-\d{2}-\d{2})/);
  return match ? match[1] : null;
}

function prevIsoDate(isoDate) {
  const [y, m, d] = isoDate.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d - 1));
  return dt.toISOString().slice(0, 10);
}

function computeStreaksFromSortedAscDates(ascDates, referenceDateIso) {
  if (!ascDates.length) {
    return { currentStreak: 0, longestStreak: 0, lastActivityDate: null };
  }
  const uniqueAsc = Array.from(new Set(ascDates)).sort();
  let longest = 1;
  let run = 1;
  for (let i = 1; i < uniqueAsc.length; i++) {
    if (prevIsoDate(uniqueAsc[i]) === uniqueAsc[i - 1]) {
      run++;
      if (run > longest) longest = run;
    } else {
      run = 1;
    }
  }

  const lastDate = uniqueAsc[uniqueAsc.length - 1];
  const yesterday = prevIsoDate(referenceDateIso);
  let current = 0;
  if (lastDate === referenceDateIso || lastDate === yesterday) {
    current = 1;
    for (let i = uniqueAsc.length - 2; i >= 0; i--) {
      if (prevIsoDate(uniqueAsc[i + 1]) === uniqueAsc[i]) {
        current++;
      } else {
        break;
      }
    }
  }

  return { currentStreak: current, longestStreak: longest, lastActivityDate: lastDate };
}

function sha256Hex(value) {
  return crypto.createHash('sha256').update(String(value)).digest('hex');
}

async function sendEmail({ to, toName = '', subject, html }) {
  if (process.env.BREVO_API_KEY) {
    const senderEmail = process.env.SMTP_USER || process.env.BREVO_SENDER_EMAIL;
    if (!senderEmail) {
      const err = new Error('Set SMTP_USER (sender email) alongside BREVO_API_KEY in Render Environment.');
      err.statusCode = 503;
      throw err;
    }
    const res = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: {
        'api-key': process.env.BREVO_API_KEY,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        sender: { name: 'CuteBuddie', email: senderEmail },
        to: [{ email: to, name: toName || to }],
        subject,
        htmlContent: html,
      }),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Brevo email error: ${errText}`);
    }
    return;
  }

  if (process.env.RESEND_API_KEY) {
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${process.env.RESEND_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: process.env.SMTP_FROM || 'CuteBuddie <onboarding@resend.dev>',
        to: [to],
        subject,
        html,
      }),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Email provider error: ${errText}`);
    }
    return;
  }

  const smtpUser = process.env.SMTP_USER;
  const smtpPass = process.env.SMTP_PASS;
  if (!smtpUser || !smtpPass) {
    const err = new Error(
      'Email service is not configured on server. Add BREVO_API_KEY or RESEND_API_KEY in Render Environment.'
    );
    err.statusCode = 503;
    throw err;
  }

  const transporter = nodemailer.createTransport(
    process.env.SMTP_HOST
      ? {
          host: process.env.SMTP_HOST,
          port: parseInt(process.env.SMTP_PORT || '587', 10),
          secure: process.env.SMTP_PORT === '465',
          connectionTimeout: 8000,
          greetingTimeout: 8000,
          socketTimeout: 10000,
          auth: { user: smtpUser, pass: smtpPass },
        }
      : {
          service: 'gmail',
          connectionTimeout: 8000,
          greetingTimeout: 8000,
          socketTimeout: 10000,
          auth: { user: smtpUser, pass: smtpPass },
        }
  );

  await transporter.sendMail({
    from: process.env.SMTP_FROM || `CuteBuddie <${smtpUser}>`,
    to,
    subject,
    html,
  });
}

async function sendPasswordResetEmail({ to, username, resetUrl }) {
  const subject = 'Reset your CuteBuddie password (valid for 15 minutes)';
  const html = `
    <div style="font-family: system-ui, -apple-system, sans-serif; max-width: 520px; margin: 0 auto; padding: 24px; color: #1b2e1b;">
      <h2 style="color: #4f772d; margin-bottom: 12px;">CuteBuddie Password Reset</h2>
      <p>Hi ${username || 'Learner'},</p>
      <p>We received a request to set or change your CuteBuddie password. Click the button below to change your password:</p>
      <p style="margin: 24px 0;">
        <a href="${resetUrl}" style="display: inline-block; padding: 12px 24px; background: #4f772d; color: #ffffff; text-decoration: none; border-radius: 999px; font-weight: 600;">
          Change Password
        </a>
      </p>
      <p style="font-size: 13px; color: #555;"><strong>Important:</strong> This link is valid for <strong>15 minutes</strong> and can only be used once.</p>
      <p style="font-size: 12px; color: #777; word-break: break-all;">If the button doesn't work, copy and paste this link:<br/>${resetUrl}</p>
    </div>
  `;
  await sendEmail({ to, toName: username || to, subject, html });
}

function sendHtml(res, status, html) {
  res.writeHead(status, { 'Content-Type': 'text/html; charset=utf-8' });
  return res.end(html);
}

function escapeHtml(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function renderResetPage({ title, heading, message, token = '', isSuccess = false, showForm = false }) {
  const safeToken = token.replace(/[^a-f0-9]/gi, '');
  const safeTitle = escapeHtml(title);
  const safeHeading = escapeHtml(heading);
  const safeMessage = escapeHtml(message);
  return `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${safeTitle}</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; background: #f5f7f2; color: #1b2e1b; margin: 0; padding: 24px; display: flex; justify-content: center; align-items: center; min-height: 100vh; }
    .card { background: #ffffff; border-radius: 20px; padding: 28px 24px; max-width: 400px; width: 100%; box-shadow: 0 10px 30px rgba(0,0,0,0.08); }
    h1 { font-size: 22px; margin: 0 0 8px; color: #1b2e1b; }
    p { font-size: 14px; color: #556055; line-height: 1.5; margin: 0 0 18px; }
    label { display: block; font-size: 13px; font-weight: 600; margin-bottom: 6px; }
    input { width: 100%; box-sizing: border-box; padding: 12px 14px; border: 1px solid #d5ddd2; border-radius: 12px; font-size: 15px; margin-bottom: 14px; }
    button { width: 100%; padding: 13px; border: none; border-radius: 12px; background: #4f772d; color: #fff; font-size: 15px; font-weight: 600; cursor: pointer; }
    button:disabled { opacity: 0.6; }
    .msg { font-size: 13px; margin-top: 12px; padding: 10px 12px; border-radius: 10px; display: none; }
    .msg.err { display: block; background: #fdecea; color: #b42318; }
    .msg.ok { display: block; background: #edf7ed; color: #2e6b27; }
    .badge { display: inline-block; padding: 4px 10px; border-radius: 999px; font-size: 12px; font-weight: 600; background: ${isSuccess ? '#edf7ed' : '#f3f4f6'}; color: ${isSuccess ? '#2e6b27' : '#374151'}; margin-bottom: 12px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">CuteBuddie</div>
    <h1>${safeHeading}</h1>
    <p>${safeMessage}</p>
    ${
      showForm
        ? `<form id="resetForm">
            <label for="pw">New Password</label>
            <input id="pw" type="password" minlength="8" placeholder="At least 8 characters" required />
            <label for="pw2">Confirm Password</label>
            <input id="pw2" type="password" minlength="8" placeholder="Re-enter password" required />
            <button id="submitBtn" type="submit">Change Password</button>
            <div id="status" class="msg"></div>
          </form>
          <script>
            document.getElementById('resetForm').addEventListener('submit', async (e) => {
              e.preventDefault();
              const pw = document.getElementById('pw').value;
              const pw2 = document.getElementById('pw2').value;
              const status = document.getElementById('status');
              const btn = document.getElementById('submitBtn');
              status.className = 'msg';
              status.textContent = '';
              if (pw.length < 8) {
                status.className = 'msg err';
                status.textContent = 'Password must be at least 8 characters.';
                return;
              }
              if (pw !== pw2) {
                status.className = 'msg err';
                status.textContent = 'Passwords do not match.';
                return;
              }
              btn.disabled = true;
              btn.textContent = 'Updating...';
              try {
                const res = await fetch('/api/reset-password', {
                  method: 'POST',
                  headers: { 'Content-Type': 'application/json' },
                  body: JSON.stringify({ token: '${safeToken}', newPassword: pw })
                });
                const data = await res.json();
                if (res.ok && data.success) {
                  document.getElementById('resetForm').innerHTML =
                    '<div class="msg ok" style="display:block;">' + data.message + '</div>';
                } else {
                  status.className = 'msg err';
                  status.textContent = data.error || 'Could not update password.';
                  btn.disabled = false;
                  btn.textContent = 'Change Password';
                }
              } catch (err) {
                status.className = 'msg err';
                status.textContent = 'Network error. Please try again.';
                btn.disabled = false;
                btn.textContent = 'Change Password';
              }
            });
          </script>`
        : ''
    }
  </div>
</body>
</html>`;
}

async function requireAuth(req, res, targetUserId) {
  const payload = verifyToken(req);
  if (!payload) {
    sendJson(res, 401, { error: 'Unauthorized: valid Bearer token required' });
    return null;
  }
  if (targetUserId !== undefined && Number(targetUserId) !== Number(payload.userId)) {
    sendJson(res, 403, { error: 'Forbidden: cannot access another user data' });
    return null;
  }
  const [rows] = await pool.query(
    'SELECT id, token_version FROM users WHERE id = ? LIMIT 1',
    [payload.userId]
  );
  if (rows.length === 0) {
    sendJson(res, 401, { error: 'Unauthorized: account no longer exists' });
    return null;
  }
  const dbVersion = Number(rows[0].token_version || 1);
  if (payload.tv !== undefined && Number(payload.tv) !== dbVersion) {
    sendJson(res, 401, { error: 'Session expired. Please sign in again.' });
    return null;
  }
  return payload;
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 1e6) {
        const err = new Error('Payload too large');
        err.statusCode = 413;
        reject(err);
      }
    });
    req.on('end', () => {
      if (!raw) return resolve({});
      try {
        const parsed = JSON.parse(raw);
        if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
          const err = new Error('JSON body must be an object');
          err.statusCode = 400;
          return reject(err);
        }
        resolve(parsed);
      } catch {
        const err = new Error('Invalid JSON body');
        err.statusCode = 400;
        reject(err);
      }
    });
    req.on('error', reject);
  });
}

function sanitizeAppRedirect(raw) {
  if (!raw || typeof raw !== 'string') return 'cutebuddie://auth';
  try {
    const parsed = new URL(raw);
    if (parsed.protocol === 'cutebuddie:' && parsed.hostname === 'auth') {
      return parsed.toString();
    }
    if (
      parsed.protocol === 'http:' &&
      (parsed.hostname === 'localhost' || parsed.hostname === '127.0.0.1')
    ) {
      return parsed.toString();
    }
  } catch {}
  return 'cutebuddie://auth';
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const derived = crypto.scryptSync(password, salt, 32).toString('hex');
  return `${salt}:${derived}`;
}

function verifyPassword(password, stored) {
  const [salt, keyHex] = (stored || '').split(':');
  if (!salt || !keyHex) return false;
  const keyBuf = Buffer.from(keyHex, 'hex');
  const derived = crypto.scryptSync(password, salt, 32);
  if (keyBuf.length !== derived.length) return false;
  return crypto.timingSafeEqual(keyBuf, derived);
}

async function findOrCreateSocialUser({ provider, providerId, email, username, avatarUrl = '' }) {
  const cleanEmail = email.trim().toLowerCase();
  let [rows] = await pool.query(
    'SELECT * FROM users WHERE (auth_provider = ? AND provider_id = ?) OR LOWER(email) = ? LIMIT 1',
    [provider, providerId, cleanEmail]
  );

  const isNewUser = rows.length === 0;
  if (isNewUser) {
    const [ins] = await pool.query(
      'INSERT INTO users (username, email, password, auth_provider, provider_id, avatar_url) VALUES (?, ?, NULL, ?, ?, ?)',
      [username, cleanEmail, provider, providerId, avatarUrl]
    );
    await pool.query('INSERT INTO user_settings (user_id) VALUES (?)', [ins.insertId]);
    [rows] = await pool.query('SELECT * FROM users WHERE id = ?', [ins.insertId]);
  } else {
    // Clear any unverified password when linking an email-only account to Google (prevents pre-register hijack)
    const shouldClearUnverifiedPassword = rows[0].auth_provider !== 'google';
    await pool.query(
      `UPDATE users
       SET username = COALESCE(NULLIF(?, ''), username),
           email = COALESCE(NULLIF(?, ''), email),
           password = ${shouldClearUnverifiedPassword ? 'NULL' : 'password'},
           auth_provider = ?,
           provider_id = COALESCE(provider_id, ?),
           avatar_url = COALESCE(NULLIF(avatar_url, ''), NULLIF(?, ''))
       WHERE id = ?`,
      [username, cleanEmail, provider, providerId, avatarUrl, rows[0].id]
    );
    await pool.query('INSERT IGNORE INTO user_settings (user_id) VALUES (?)', [rows[0].id]);
    [rows] = await pool.query('SELECT * FROM users WHERE id = ?', [rows[0].id]);
  }

  const user = rows[0];
  const token = signToken({ userId: user.id, email: user.email, tv: Number(user.token_version || 1) });
  return {
    isNewUser,
    token,
    user: {
      id: user.id,
      username: user.username,
      email: user.email,
      bio: user.bio || '',
      avatarUrl: user.avatar_url || '',
    },
  };
}

function getLanIp() {
  for (const ifaces of Object.values(os.networkInterfaces())) {
    for (const iface of ifaces || []) {
      if (iface.family === 'IPv4' && !iface.internal) return iface.address;
    }
  }
  return 'localhost';
}

async function resolveSkillId(skillId, skillName, category = 'General', ownerUserId = null) {
  if (skillId) return Number(skillId);
  if (!skillName) return null;
  const trimmed = String(skillName).trim();
  if (/^\d+$/.test(trimmed)) {
    const numId = Number(trimmed);
    const [rmRows] = await pool.query('SELECT skill_id FROM roadmaps WHERE id = ? LIMIT 1', [numId]);
    if (rmRows.length > 0 && rmRows[0].skill_id) return rmRows[0].skill_id;
    const [skRows] = await pool.query('SELECT id FROM skills WHERE id = ? LIMIT 1', [numId]);
    if (skRows.length > 0) return skRows[0].id;
    return null;
  }
  const [rows] = await pool.query(
    'SELECT id FROM skills WHERE LOWER(skill_name) = LOWER(?) AND (created_by_user_id IS NULL OR created_by_user_id = ?) LIMIT 1',
    [trimmed, ownerUserId]
  );
  if (rows.length > 0) return rows[0].id;
  const [ins] = await pool.query(
    'INSERT INTO skills (skill_name, category, description, created_by_user_id) VALUES (?, ?, ?, ?)',
    [trimmed.slice(0, 100), category, `${trimmed} learning track`, ownerUserId]
  );
  return ins.insertId;
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') return sendJson(res, 204, {});

  const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  const pathname = url.pathname.replace(/\/+$/, '') || '/';
  const parts = pathname.split('/').filter(Boolean);

  try {
    // 1. GET/HEAD /api/health
    if ((req.method === 'GET' || req.method === 'HEAD') && pathname === '/api/health') {
      if (req.method === 'HEAD') {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        return res.end();
      }
      return sendJson(res, 200, {
        status: 'ok',
        message: 'Learning Roadmap API is running',
        timestamp: new Date().toISOString(),
      });
    }

    // 1b. GET/HEAD /delete-account (Play Store Account & Data Deletion instructions page)
    if ((req.method === 'GET' || req.method === 'HEAD') && pathname === '/delete-account') {
      if (req.method === 'HEAD') {
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        return res.end();
      }
      return sendHtml(
        res,
        200,
        `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>CuteBuddie - Account &amp; Data Deletion</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; max-width: 680px; margin: 40px auto; padding: 0 20px; color: #111; line-height: 1.6; }
    h1, h2 { color: #111; }
    .card { background: #fafafa; border: 1px solid #e4e4e7; border-radius: 14px; padding: 20px; margin: 16px 0; }
  </style>
</head>
<body>
  <h1>CuteBuddie &ndash; Account &amp; Data Deletion</h1>
  <p>You can permanently delete your <strong>CuteBuddie</strong> account or clear your learning data at any time.</p>
  <div class="card">
    <h2>Option 1: Delete Account in the App</h2>
    <ol>
      <li>Open the <strong>CuteBuddie</strong> app and sign in.</li>
      <li>Go to <strong>Settings &rarr; Privacy &amp; Security &rarr; Delete Account</strong>.</li>
      <li>Confirm deletion. Your account, profile, enrolled roadmaps, quiz results, and daily practice records are permanently deleted immediately.</li>
    </ol>
  </div>
  <div class="card">
    <h2>Option 2: Clear Learning Data Without Deleting Your Account</h2>
    <p>In the app, go to <strong>Settings &rarr; General &rarr; Clear Cache</strong> to erase enrolled roadmaps, quiz history, and daily practice data while keeping your login account active.</p>
  </div>
  <div class="card">
    <h2>Option 3: Request Deletion via Email</h2>
    <p>Send an email from your registered address to <a href="mailto:manbhalodiya22@gmail.com">manbhalodiya22@gmail.com</a> with subject <em>&ldquo;CuteBuddie Account Deletion Request&rdquo;</em>. Requests are processed within 7 days with zero additional retention.</p>
  </div>
</body>
</html>`
      );
    }

    // 1c. GET/HEAD /privacy (Play Store Privacy Policy page)
    if ((req.method === 'GET' || req.method === 'HEAD') && pathname === '/privacy') {
      if (req.method === 'HEAD') {
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        return res.end();
      }
      return sendHtml(
        res,
        200,
        `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>CuteBuddie - Privacy Policy</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; max-width: 680px; margin: 40px auto; padding: 0 20px; color: #111; line-height: 1.6; }
    h1, h2 { color: #111; }
  </style>
</head>
<body>
  <h1>CuteBuddie Privacy Policy</h1>
  <p>CuteBuddie (&ldquo;we&rdquo;, &ldquo;our&rdquo;) respects your privacy. This policy explains what data we collect and how it is used.</p>
  <h2>Data We Collect</h2>
  <ul>
    <li><strong>Account Information:</strong> Name, email address, and user ID for authentication and account management.</li>
    <li><strong>Learning Activity:</strong> Enrolled roadmaps, completed modules, quiz scores, and daily practice streaks to personalize your learning experience.</li>
  </ul>
  <h2>Data Security &amp; Sharing</h2>
  <p>All data is transmitted over HTTPS. We do not sell or share your personal data with third-party advertisers.</p>
  <h2>Data Deletion</h2>
  <p>You can permanently delete your account inside the app under <strong>Settings &rarr; Privacy &amp; Security &rarr; Delete Account</strong>, or view instructions at <a href="/delete-account">/delete-account</a>.</p>
  <h2>Contact</h2>
  <p>Questions? Contact <a href="mailto:manbhalodiya22@gmail.com">manbhalodiya22@gmail.com</a>.</p>
</body>
</html>`
      );
    }

    // 2. POST /api/register
    if (req.method === 'POST' && pathname === '/api/register') {
      const ip = getClientIp(req);
      if (!checkRateLimit(`reg:${ip}`, 15, 15 * 60 * 1000)) {
        return sendJson(res, 429, { error: 'Too many registration attempts. Please try again later.' });
      }
      const { username, email, password, bio = '' } = await readBody(req);
      if (!validateUsername(username)) {
        return sendJson(res, 400, { error: 'Full name must be between 2 and 80 characters.' });
      }
      if (!isValidEmail(email)) {
        return sendJson(res, 400, { error: 'Please provide a valid email address.' });
      }
      if (!password || String(password).trim().length === 0 || String(password).length < 8) {
        return sendJson(res, 400, { error: 'Password must be at least 8 non-space characters.' });
      }
      const cleanName = String(username).trim();
      const cleanEmail = String(email).trim().toLowerCase();
      const [existing] = await pool.query(
        'SELECT id, email, username, password FROM users WHERE LOWER(email) = ? OR LOWER(username) = ? LIMIT 1',
        [cleanEmail, cleanName.toLowerCase()]
      );
      if (existing.length > 0) {
        if (String(existing[0].email || '').toLowerCase() === cleanEmail) {
          return sendJson(res, 409, {
            error: existing[0].password
              ? 'An account with this email already exists. Please sign in.'
              : 'This email is linked with Google Sign-In. Please continue with Google or use Forgot Password.',
          });
        }
        return sendJson(res, 409, { error: 'This username is already taken.' });
      }
      const hashed = hashPassword(String(password));
      const [result] = await pool.query(
        'INSERT INTO users (username, email, password, bio, token_version) VALUES (?, ?, ?, ?, 1)',
        [cleanName, cleanEmail, hashed, String(bio || '').slice(0, 500)]
      );
      await pool.query('INSERT INTO user_settings (user_id) VALUES (?)', [result.insertId]);
      const user = { id: result.insertId, username: cleanName, email: cleanEmail };
      const token = signToken({ userId: user.id, email: user.email, tv: 1 });
      return sendJson(res, 201, { success: true, isNewUser: true, token, user });
    }

    // 3. POST /api/login
    if (req.method === 'POST' && pathname === '/api/login') {
      const { email, password } = await readBody(req);
      if (!email || !password) {
        return sendJson(res, 400, { error: 'email and password are required' });
      }
      const identifier = String(email).trim().toLowerCase();
      const ip = getClientIp(req);
      if (
        !checkRateLimit(`login_ip:${ip}`, 30, 15 * 60 * 1000) ||
        !checkRateLimit(`login_id:${identifier}`, 10, 15 * 60 * 1000)
      ) {
        return sendJson(res, 429, { error: 'Too many login attempts. Please wait 15 minutes and try again.' });
      }
      const [rows] = await pool.query(
        'SELECT * FROM users WHERE LOWER(email) = ? OR LOWER(username) = ? LIMIT 1',
        [identifier, identifier]
      );
      if (rows.length === 0) {
        return sendJson(res, 401, { error: 'Invalid email or password' });
      }
      if (!rows[0].password) {
        return sendJson(res, 401, {
          error: 'This account uses Google Sign-In. Please tap Continue with Google.',
        });
      }
      if (!verifyPassword(String(password), rows[0].password)) {
        return sendJson(res, 401, { error: 'Invalid email or password' });
      }
      const user = rows[0];
      const token = signToken({ userId: user.id, email: user.email, tv: Number(user.token_version || 1) });
      return sendJson(res, 200, {
        success: true,
        isNewUser: false,
        token,
        user: {
          id: user.id,
          username: user.username,
          email: user.email,
          bio: user.bio || '',
          avatarUrl: user.avatar_url || '',
        },
      });
    }

    // 3b. POST /api/auth/google
    if (req.method === 'POST' && pathname === '/api/auth/google') {
      const { idToken, accessToken } = await readBody(req);
      if (!idToken && !accessToken) {
        return sendJson(res, 400, { error: 'idToken or accessToken is required' });
      }

      const expectedClientId = process.env.GOOGLE_CLIENT_ID;
      let profile;
      if (idToken) {
        const gRes = await fetch(
          `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`
        );
        if (!gRes.ok) return sendJson(res, 401, { error: 'Invalid Google idToken' });
        profile = await gRes.json();
        if (expectedClientId && profile.aud !== expectedClientId) {
          return sendJson(res, 401, { error: 'Google token audience mismatch' });
        }
      } else {
        if (expectedClientId) {
          const tRes = await fetch(
            `https://oauth2.googleapis.com/tokeninfo?access_token=${encodeURIComponent(accessToken)}`
          );
          if (!tRes.ok) return sendJson(res, 401, { error: 'Invalid Google accessToken' });
          const tInfo = await tRes.json();
          if (tInfo.aud !== expectedClientId && tInfo.azp !== expectedClientId) {
            return sendJson(res, 401, { error: 'Google token audience mismatch' });
          }
        }
        const gRes = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
          headers: { Authorization: `Bearer ${accessToken}` },
        });
        if (!gRes.ok) return sendJson(res, 401, { error: 'Invalid Google accessToken' });
        profile = await gRes.json();
      }

      if (!profile.email || !profile.sub) {
        return sendJson(res, 401, { error: 'Google account missing email or sub' });
      }

      const authResult = await findOrCreateSocialUser({
        provider: 'google',
        providerId: String(profile.sub),
        email: profile.email,
        username: profile.name || profile.email.split('@')[0],
        avatarUrl: profile.picture || '',
      });
      return sendJson(res, 200, { success: true, ...authResult });
    }

    // 3c. GET /api/auth/google/start (Browser OAuth redirect flow for mobile/web)
    if (req.method === 'GET' && pathname === '/api/auth/google/start') {
      const clientId = process.env.GOOGLE_CLIENT_ID;
      if (!clientId) {
        return sendJson(res, 500, { error: 'GOOGLE_CLIENT_ID is not configured on server' });
      }
      const proto = (req.headers['x-forwarded-proto'] || 'https').toString().split(',')[0].trim();
      const callbackUrl = `${proto}://${req.headers.host}/api/auth/google/callback`;
      const requestedRedirect = url.searchParams.get('redirect') || 'cutebuddie://auth';
      const safeRedirect = sanitizeAppRedirect(requestedRedirect);
      const nonce = (url.searchParams.get('nonce') || '').trim();
      const statePayload = JSON.stringify({ r: safeRedirect, n: nonce });

      const googleAuthUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
      googleAuthUrl.searchParams.set('client_id', clientId);
      googleAuthUrl.searchParams.set('redirect_uri', callbackUrl);
      googleAuthUrl.searchParams.set('response_type', 'code');
      googleAuthUrl.searchParams.set('scope', 'openid email profile');
      googleAuthUrl.searchParams.set('prompt', 'select_account consent');
      googleAuthUrl.searchParams.set('state', statePayload);

      res.writeHead(302, { Location: googleAuthUrl.toString() });
      return res.end();
    }

function sendAppRedirect(res, targetUrl) {
  res.writeHead(302, { Location: targetUrl });
  return res.end();
}

    // 3d. GET /api/auth/google/callback (Exchanges Google code and redirects back to app)
    if (req.method === 'GET' && pathname === '/api/auth/google/callback') {
      const rawState = url.searchParams.get('state') || 'cutebuddie://auth';
      let stateRedirect = rawState;
      let stateNonce = '';
      if (rawState.startsWith('{')) {
        try {
          const parsedState = JSON.parse(rawState);
          stateRedirect = parsedState.r || 'cutebuddie://auth';
          stateNonce = parsedState.n || '';
        } catch {}
      }
      const appRedirect = sanitizeAppRedirect(stateRedirect);

      try {
        const oauthError = url.searchParams.get('error');
        const code = url.searchParams.get('code');
        if (oauthError || !code) {
          const target = new URL(appRedirect);
          target.searchParams.set('error', oauthError || 'cancelled');
          return sendAppRedirect(res, target.toString());
        }

        const clientId = process.env.GOOGLE_CLIENT_ID;
        const clientSecret = process.env.GOOGLE_CLIENT_SECRET;
        if (!clientId || !clientSecret) {
          const target = new URL(appRedirect);
          target.searchParams.set('error', 'Server Google OAuth not configured');
          return sendAppRedirect(res, target.toString());
        }

        const proto = (req.headers['x-forwarded-proto'] || 'https').toString().split(',')[0].trim();
        const callbackUrl = `${proto}://${req.headers.host}/api/auth/google/callback`;

        const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
          method: 'POST',
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
          body: new URLSearchParams({
            code,
            client_id: clientId,
            client_secret: clientSecret,
            redirect_uri: callbackUrl,
            grant_type: 'authorization_code',
          }),
        });
        const tokenData = await tokenRes.json();
        if (!tokenRes.ok || !tokenData.access_token) {
          console.error('[Google OAuth] token exchange failed:', tokenData);
          const target = new URL(appRedirect);
          target.searchParams.set('error', 'Failed to exchange Google code');
          return sendAppRedirect(res, target.toString());
        }

        const userRes = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
          headers: { Authorization: `Bearer ${tokenData.access_token}` },
        });
        const profile = await userRes.json();
        if (!userRes.ok || !profile.email || !profile.sub) {
          console.error('[Google OAuth] userinfo failed:', profile);
          const target = new URL(appRedirect);
          target.searchParams.set('error', 'Failed to read Google profile');
          return sendAppRedirect(res, target.toString());
        }

        const authResult = await findOrCreateSocialUser({
          provider: 'google',
          providerId: String(profile.sub),
          email: profile.email,
          username: profile.name || profile.email.split('@')[0],
          avatarUrl: profile.picture || '',
        });

        const target = new URL(appRedirect);
        target.searchParams.set('token', authResult.token);
        target.searchParams.set('userId', String(authResult.user.id));
        target.searchParams.set('username', authResult.user.username || '');
        target.searchParams.set('email', authResult.user.email || '');
        target.searchParams.set('isNewUser', authResult.isNewUser ? '1' : '0');
        if (stateNonce) {
          target.searchParams.set('nonce', stateNonce);
        }
        if (authResult.user.avatarUrl) {
          target.searchParams.set('avatarUrl', authResult.user.avatarUrl);
        }

        return sendAppRedirect(res, target.toString());
      } catch (err) {
        console.error('[Google OAuth] callback error:', err);
        const target = new URL(appRedirect);
        target.searchParams.set('error', 'Google login server error');
        return sendAppRedirect(res, target.toString());
      }
    }

    // 3e. POST /api/forgot-password (Sends 15-minute reset link to user email)
    if (req.method === 'POST' && pathname === '/api/forgot-password') {
      const ip = getClientIp(req);
      if (!checkRateLimit(`fp:${ip}`, 10, 15 * 60 * 1000)) {
        return sendJson(res, 429, { error: 'Too many reset requests. Please try again later.' });
      }
      const { email } = await readBody(req);
      if (!isValidEmail(email)) {
        return sendJson(res, 400, { error: 'Please enter a valid email address' });
      }
      await ensurePasswordResetsTable();
      const cleanEmail = String(email).trim().toLowerCase();
      const neutralMsg = 'If an account exists for this email, a password reset link has been sent (valid for 15 minutes).';
      const [users] = await pool.query(
        'SELECT id, username, email FROM users WHERE LOWER(email) = ? LIMIT 1',
        [cleanEmail]
      );
      if (users.length === 0) {
        return sendJson(res, 200, { success: true, message: neutralMsg });
      }

      const user = users[0];
      const rawToken = crypto.randomBytes(32).toString('hex');
      const tokenHash = sha256Hex(rawToken);

      const proto = (req.headers['x-forwarded-proto'] || 'https').toString().split(',')[0].trim();
      const resetUrl = `${proto}://${req.headers.host}/reset-password?token=${rawToken}`;

      // Send email first so a failed send does not cancel an existing valid reset link
      try {
        await sendPasswordResetEmail({
          to: user.email,
          username: user.username,
          resetUrl,
        });
      } catch (mailErr) {
        console.warn('[ForgotPassword] Mail delivery failed:', mailErr.message);
        return sendJson(res, 503, {
          error: 'Could not send reset email right now. Please try again later.',
        });
      }

      await pool.query('UPDATE password_resets SET used_at = NOW() WHERE user_id = ? AND used_at IS NULL', [
        user.id,
      ]);
      await pool.query(
        'INSERT INTO password_resets (user_id, token_hash, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 15 MINUTE))',
        [user.id, tokenHash]
      );

      return sendJson(res, 200, {
        success: true,
        message: neutralMsg,
      });
    }

    // 3f. GET /reset-password?token=... (Web page for 15-minute password change link)
    if (req.method === 'GET' && pathname === '/reset-password') {
      const token = url.searchParams.get('token') || '';
      if (!token) {
        return sendHtml(
          res,
          400,
          renderResetPage({
            title: 'Invalid Link - CuteBuddie',
            heading: 'Invalid Reset Link',
            message: 'The password reset link is missing a token. Please request a new reset email in the CuteBuddie app.',
          })
        );
      }

      await ensurePasswordResetsTable();
      const tokenHash = sha256Hex(token);
      const [rows] = await pool.query(
        `SELECT pr.id, pr.expires_at, pr.used_at, u.email
         FROM password_resets pr
         JOIN users u ON u.id = pr.user_id
         WHERE pr.token_hash = ? LIMIT 1`,
        [tokenHash]
      );

      if (rows.length === 0 || rows[0].used_at !== null || new Date(rows[0].expires_at) <= new Date()) {
        return sendHtml(
          res,
          410,
          renderResetPage({
            title: 'Link Expired - CuteBuddie',
            heading: 'Reset Link Expired',
            message:
              'This password reset link has expired (links are valid for 15 minutes) or has already been used. Please request a new reset link in the CuteBuddie app.',
          })
        );
      }

      return sendHtml(
        res,
        200,
        renderResetPage({
          title: 'Change Password - CuteBuddie',
          heading: 'Change Password',
          message: `Enter a new password for <strong>${rows[0].email}</strong>. This link expires 15 minutes after it was sent.`,
          token,
          showForm: true,
        })
      );
    }

    // 3g. POST /api/reset-password (Applies new password if token is valid & < 15 minutes old)
    if (req.method === 'POST' && pathname === '/api/reset-password') {
      const { token, newPassword } = await readBody(req);
      if (!token || !newPassword || String(newPassword).trim().length === 0 || String(newPassword).length < 8) {
        return sendJson(res, 400, {
          error: 'Valid token and a new password (at least 8 non-space characters) are required',
        });
      }

      await ensurePasswordResetsTable();
      const tokenHash = sha256Hex(token);
      const [rows] = await pool.query(
        `SELECT id, user_id, expires_at, used_at
         FROM password_resets
         WHERE token_hash = ? LIMIT 1`,
        [tokenHash]
      );

      if (rows.length === 0 || rows[0].used_at !== null || new Date(rows[0].expires_at) <= new Date()) {
        return sendJson(res, 410, {
          error: 'This reset link has expired (valid for 15 minutes) or was already used.',
        });
      }

      const hashed = hashPassword(String(newPassword));
      await pool.query('UPDATE users SET password = ?, token_version = token_version + 1 WHERE id = ?', [
        hashed,
        rows[0].user_id,
      ]);
      await pool.query('UPDATE password_resets SET used_at = NOW() WHERE id = ?', [rows[0].id]);

      return sendJson(res, 200, {
        success: true,
        message: 'Password updated! You can now sign in to CuteBuddie with your email and new password.',
      });
    }

    // 3h. POST /api/change-password (Verifies current password against DB and updates to new password)
    if (req.method === 'POST' && pathname === '/api/change-password') {
      const { userId = 1, currentPassword, newPassword } = await readBody(req);
      const uid = parseInt(userId, 10);
      if (!(await requireAuth(req, res, uid))) return;

      if (!currentPassword || !newPassword || String(newPassword).trim().length === 0 || String(newPassword).length < 8) {
        return sendJson(res, 400, {
          error: 'Current password and a new password (at least 8 non-space characters) are required.',
        });
      }

      const [rows] = await pool.query(
        'SELECT id, password FROM users WHERE id = ? LIMIT 1',
        [uid]
      );
      if (rows.length === 0) {
        return sendJson(res, 404, { error: 'User not found.' });
      }
      const user = rows[0];
      if (!user.password) {
        return sendJson(res, 400, {
          error: 'This account uses Google Sign-In and has no local password set.',
        });
      }
      if (!verifyPassword(String(currentPassword), user.password)) {
        return sendJson(res, 401, {
          error: 'Current password is incorrect.',
        });
      }

      const hashed = hashPassword(String(newPassword));
      await pool.query('UPDATE users SET password = ?, token_version = token_version + 1 WHERE id = ?', [
        hashed,
        uid,
      ]);
      const [tvRows] = await pool.query('SELECT email, token_version FROM users WHERE id = ? LIMIT 1', [uid]);
      const newToken = tvRows.length > 0
        ? signToken({ userId: uid, email: tvRows[0].email, tv: Number(tvRows[0].token_version || 1) })
        : null;
      return sendJson(res, 200, {
        success: true,
        ...(newToken ? { token: newToken } : {}),
        message: 'Password updated successfully.',
      });
    }

    // 3i. POST /api/support (Sends support / problem report / feedback to manbhalodiya22@gmail.com)
    if (req.method === 'POST' && pathname === '/api/support') {
      const {
        userId = 1,
        type = 'Support',
        category = 'General',
        message = '',
        userEmail = '',
        userName = '',
      } = await readBody(req);
      const uid = parseInt(userId, 10);
      if (!(await requireAuth(req, res, uid))) return;
      const trimmed = String(message).trim();
      if (!trimmed) {
        return sendJson(res, 400, { error: 'Please enter a message before submitting.' });
      }

      await ensureSupportTicketsTable();
      const recipient = 'manbhalodiya22@gmail.com';
      const safeType = String(type).trim() || 'Support';
      const safeCategory = String(category).trim() || 'General';
      const safeName = String(userName).trim() || `User #${uid}`;
      const safeEmail = String(userEmail).trim() || 'Not provided';

      let deliveredViaEmail = false;
      try {
        await sendEmail({
          to: recipient,
          subject: `[CuteBuddie ${safeType}] ${safeCategory} - from ${safeName}`,
          html: `
            <div style="font-family: Arial, sans-serif; line-height: 1.5; color: #111;">
              <h3>New ${safeType} Submission</h3>
              <p><strong>From:</strong> ${safeName} (${safeEmail}, ID: ${uid})</p>
              <p><strong>Category:</strong> ${safeCategory}</p>
              <p><strong>Message:</strong></p>
              <div style="padding: 12px; background: #f4f4f5; border-radius: 8px;">${trimmed.replace(/</g, '&lt;').replace(/\n/g, '<br/>')}</div>
            </div>
          `,
        });
        deliveredViaEmail = true;
      } catch (mailErr) {
        console.warn('[Support] Email delivery skipped/failed:', mailErr.message);
      }

      await pool.query(
        `INSERT INTO support_tickets
          (user_id, ticket_type, category, user_email, user_name, message, recipient_email, delivered_via_email)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [uid, safeType, safeCategory, safeEmail, safeName, trimmed, recipient, deliveredViaEmail]
      );

      if (!deliveredViaEmail) {
        return sendJson(res, 503, {
          success: false,
          deliveredViaEmail: false,
          error: 'Request saved, but email delivery failed on server.',
        });
      }

      return sendJson(res, 200, {
        success: true,
        deliveredViaEmail: true,
        message: 'Thank you! Your message has been sent.',
      });
    }

    // 3j. POST /api/cache/clear (Clears all user learning/progress data & updates DB state)
    if (req.method === 'POST' && pathname === '/api/cache/clear') {
      const { userId = 1 } = await readBody(req).catch(() => ({}));
      const uid = parseInt(userId, 10);
      if (!(await requireAuth(req, res, uid))) return;

      const queries = [
        'DELETE rs FROM roadmap_stages rs JOIN roadmaps r ON r.id = rs.roadmap_id WHERE r.user_id = ?',
        'DELETE FROM roadmaps WHERE user_id = ?',
        'DELETE FROM user_skills WHERE user_id = ?',
        'DELETE FROM assessment_results WHERE user_id = ?',
        'DELETE FROM quiz_reports WHERE user_id = ?',
        'DELETE FROM daily_question_attempts WHERE user_id = ?',
        'DELETE FROM daily_practice_activity WHERE user_id = ?',
        'DELETE FROM user_streaks WHERE user_id = ?',
        'DELETE FROM user_achievement_badges WHERE user_id = ?',
        'DELETE FROM projects WHERE user_id = ?',
        'DELETE FROM learning_progress WHERE user_id = ?',
      ];
      for (const q of queries) {
        try {
          await pool.query(q, [uid]);
        } catch (err) {
          if (err && err.code === 'ER_NO_SUCH_TABLE') continue;
          throw err;
        }
      }

      return sendJson(res, 200, {
        success: true,
        message: 'All cached data cleared.',
      });
    }

    // 4. GET /api/profile/:userId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'profile') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const [userRows] = await pool.query(
        'SELECT id, username, email, bio, avatar_url, created_at FROM users WHERE id = ?',
        [userId]
      );
      if (userRows.length === 0) return sendJson(res, 404, { error: 'User not found' });

      const user = userRows[0];
      const [skillRows] = await pool.query(
        `SELECT s.skill_name FROM user_skills us
         JOIN skills s ON s.id = us.skill_id
         WHERE us.user_id = ?`,
        [userId]
      );
      const [activeRows] = await pool.query(
        'SELECT title FROM roadmaps WHERE user_id = ? AND is_active = TRUE LIMIT 1',
        [userId]
      );

      return sendJson(res, 200, {
        id: user.id,
        username: user.username,
        email: user.email,
        bio: user.bio || '',
        avatarUrl: user.avatar_url || '',
        selectedSkills: skillRows.map((s) => s.skill_name),
        activeRoadmap: activeRows.length > 0 ? activeRows[0].title : '',
      });
    }

    // 5. PUT /api/profile/:userId
    if (req.method === 'PUT' && parts[0] === 'api' && parts[1] === 'profile') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const { username, email, bio, avatarUrl, selectedSkills } = await readBody(req);

      let cleanName = null;
      if (username !== undefined && username !== null) {
        if (!validateUsername(username)) {
          return sendJson(res, 400, { error: 'Full name must be between 2 and 80 characters.' });
        }
        cleanName = String(username).trim();
        const [selfRows] = await pool.query('SELECT username FROM users WHERE id = ? LIMIT 1', [userId]);
        const currentName = (selfRows[0]?.username || '').trim().toLowerCase();
        if (cleanName.toLowerCase() !== currentName) {
          const [dupUser] = await pool.query(
            'SELECT id FROM users WHERE LOWER(username) = ? AND id <> ? LIMIT 1',
            [cleanName.toLowerCase(), userId]
          );
          if (dupUser.length > 0) {
            return sendJson(res, 409, { error: 'This username is already taken.' });
          }
        }
      }

      let cleanEmail = null;
      if (email !== undefined && email !== null) {
        if (!isValidEmail(email)) {
          return sendJson(res, 400, { error: 'Please provide a valid email address.' });
        }
        cleanEmail = String(email).trim().toLowerCase();
        const [dupEmail] = await pool.query(
          'SELECT id FROM users WHERE LOWER(email) = ? AND id <> ? LIMIT 1',
          [cleanEmail, userId]
        );
        if (dupEmail.length > 0) {
          return sendJson(res, 409, { error: 'This email is already in use by another account.' });
        }
      }

      const cleanBio = bio !== undefined && bio !== null ? String(bio).slice(0, 500) : null;
      const cleanAvatar = avatarUrl !== undefined && avatarUrl !== null ? String(avatarUrl).slice(0, 65000) : null;

      await pool.query(
        `UPDATE users
         SET username = COALESCE(?, username),
             email = COALESCE(?, email),
             bio = COALESCE(?, bio),
             avatar_url = COALESCE(?, avatar_url)
         WHERE id = ?`,
        [cleanName, cleanEmail, cleanBio, cleanAvatar, userId]
      );

      if (Array.isArray(selectedSkills)) {
        await pool.query('DELETE FROM user_skills WHERE user_id = ?', [userId]);
        for (const name of selectedSkills) {
          const skillId = await resolveSkillId(null, name);
          if (skillId) {
            await pool.query(
              'INSERT IGNORE INTO user_skills (user_id, skill_id) VALUES (?, ?)',
              [userId, skillId]
            );
          }
        }
      }

      return sendJson(res, 200, { success: true });
    }

    // 5b. DELETE /api/account/:userId (deletes user + all user data across all tables)
    if (req.method === 'DELETE' && parts[0] === 'api' && parts[1] === 'account') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const cleanupQueries = [
        'DELETE FROM daily_question_attempts WHERE user_id = ?',
        'DELETE FROM daily_practice_activity WHERE user_id = ?',
        'DELETE FROM user_streaks WHERE user_id = ?',
        'DELETE FROM user_achievement_badges WHERE user_id = ?',
        'DELETE FROM quiz_reports WHERE user_id = ?',
        'DELETE FROM support_tickets WHERE user_id = ?',
      ];
      for (const q of cleanupQueries) {
        try {
          await pool.query(q, [userId]);
        } catch (err) {
          if (err && err.code === 'ER_NO_SUCH_TABLE') continue;
          throw err;
        }
      }
      await pool.query('DELETE FROM users WHERE id = ?', [userId]);
      return sendJson(res, 200, {
        success: true,
        message: 'Account and all user data permanently deleted',
      });
    }

    // 6. GET /api/skills (public catalog only, excluding user-created custom titles)
    if (req.method === 'GET' && pathname === '/api/skills') {
      const [rows] = await pool.query(
        'SELECT * FROM skills WHERE created_by_user_id IS NULL ORDER BY id ASC'
      );
      return sendJson(res, 200, rows);
    }

    // 7. POST /api/user-skills
    if (req.method === 'POST' && pathname === '/api/user-skills') {
      const { userId = 1, skillIds, skillNames } = await readBody(req);
      if (!(await requireAuth(req, res, userId))) return;

      if (!Array.isArray(skillIds) && !Array.isArray(skillNames)) {
        return sendJson(res, 400, { error: 'skillIds or skillNames array is required' });
      }

      const resolvedIds = [];
      if (Array.isArray(skillIds)) {
        const cleanIds = skillIds.map((id) => Number(id));
        if (cleanIds.some((id) => !Number.isInteger(id) || id <= 0)) {
          return sendJson(res, 400, { error: 'All skillIds must be positive integers' });
        }
        if (cleanIds.length > 0) {
          const [found] = await pool.query(
            'SELECT id FROM skills WHERE id IN (?)',
            [cleanIds]
          );
          const foundSet = new Set(found.map((r) => Number(r.id)));
          if (cleanIds.some((id) => !foundSet.has(id))) {
            return sendJson(res, 400, { error: 'One or more skillIds do not exist' });
          }
          resolvedIds.push(...cleanIds);
        }
      } else {
        for (const name of skillNames) {
          const trimmed = String(name || '').trim();
          if (!trimmed) {
            return sendJson(res, 400, { error: 'Skill names cannot be empty' });
          }
          const sid = await resolveSkillId(null, trimmed, 'General', userId);
          if (sid) resolvedIds.push(sid);
        }
      }

      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();
        await conn.query('DELETE FROM user_skills WHERE user_id = ?', [userId]);
        for (const sid of resolvedIds) {
          await conn.query('INSERT IGNORE INTO user_skills (user_id, skill_id) VALUES (?, ?)', [
            userId,
            sid,
          ]);
        }
        await conn.commit();
      } catch (txErr) {
        await conn.rollback();
        throw txErr;
      } finally {
        conn.release();
      }

      return sendJson(res, 200, { success: true });
    }

    // 8. GET /api/settings/:userId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'settings') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const [rows] = await pool.query('SELECT * FROM user_settings WHERE user_id = ?', [userId]);
      if (rows.length === 0) return sendJson(res, 404, { error: 'Settings not found' });

      const s = rows[0];
      let parsedNotif = null;
      if (s.notification_json) {
        try {
          parsedNotif = JSON.parse(s.notification_json);
        } catch (_) {}
      }
      return sendJson(res, 200, {
        themeMode: s.theme_mode,
        language: s.language,
        userRole: s.user_role || null,
        interestedDomain: s.interested_domain || null,
        learningPreferences: {
          dailyLearningTime: s.daily_learning_time,
          primaryGoal: s.primary_goal,
          experienceLevel: s.experience_level,
        },
        notificationSettings: parsedNotif || {
          learningReminders: Boolean(s.notifications_enabled),
          dailyReminder: Boolean(s.notifications_enabled),
          roadmapProgress: Boolean(s.notifications_enabled),
          assessmentReminders: Boolean(s.notifications_enabled),
          learningStreakReminders: Boolean(s.notifications_enabled),
          achievementNotifications: Boolean(s.notifications_enabled),
        },
      });
    }

    // 9. PUT /api/settings/:userId
    if (req.method === 'PUT' && parts[0] === 'api' && parts[1] === 'settings') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const {
        themeMode,
        language,
        userRole,
        interestedDomain,
        learningPreferences,
        notificationSettings,
        notificationsEnabled,
      } = await readBody(req);

      const updates = [];
      const values = [];

      if (themeMode !== undefined) {
        updates.push('theme_mode = ?');
        values.push(themeMode);
      }
      if (language !== undefined) {
        updates.push('language = ?');
        values.push(language);
      }
      if (userRole !== undefined) {
        updates.push('user_role = ?');
        values.push(userRole);
      }
      if (interestedDomain !== undefined) {
        updates.push('interested_domain = ?');
        values.push(interestedDomain);
      }
      if (learningPreferences) {
        if (learningPreferences.dailyLearningTime !== undefined) {
          updates.push('daily_learning_time = ?');
          values.push(learningPreferences.dailyLearningTime);
        }
        if (learningPreferences.primaryGoal !== undefined) {
          updates.push('primary_goal = ?');
          values.push(learningPreferences.primaryGoal);
        }
        if (learningPreferences.experienceLevel !== undefined) {
          updates.push('experience_level = ?');
          values.push(learningPreferences.experienceLevel);
        }
      }
      const notifFlag =
        notificationsEnabled ?? notificationSettings?.learningReminders;
      if (notifFlag !== undefined) {
        updates.push('notifications_enabled = ?');
        values.push(Boolean(notifFlag));
      }
      if (notificationSettings !== undefined) {
        updates.push('notification_json = ?');
        values.push(JSON.stringify(notificationSettings));
      }

      if (updates.length > 0) {
        values.push(userId);
        await pool.query(`UPDATE user_settings SET ${updates.join(', ')} WHERE user_id = ?`, values);
      }

      return sendJson(res, 200, { success: true });
    }

    // 10. GET /api/courses/:skillId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'courses' && parts[2]) {
      const skillId = parseInt(parts[2], 10);
      const [rows] = await pool.query('SELECT * FROM courses WHERE skill_id = ? ORDER BY id ASC', [
        skillId,
      ]);
      return sendJson(res, 200, rows);
    }

    // 11. GET /api/lessons/:courseId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'lessons' && parts[2]) {
      const courseId = parseInt(parts[2], 10);
      const [rows] = await pool.query(
        'SELECT * FROM lessons WHERE course_id = ? ORDER BY lesson_order ASC',
        [courseId]
      );
      return sendJson(res, 200, rows);
    }

    // 12. GET /api/roadmaps/:userId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'roadmaps') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const [roadmaps] = await pool.query(
        `SELECT r.*, s.skill_name, s.category, s.description AS skill_description
         FROM roadmaps r
         JOIN skills s ON s.id = r.skill_id
         WHERE r.user_id = ?
         ORDER BY r.is_active DESC, r.id ASC`,
        [userId]
      );

      for (const rm of roadmaps) {
        const [stages] = await pool.query(
          'SELECT * FROM roadmap_stages WHERE roadmap_id = ? ORDER BY stage_order ASC',
          [rm.id]
        );
        rm.stages = stages;
        rm.completedPhaseIndices = stages
          .map((st, idx) => (st.status === 'Completed' ? idx : -1))
          .filter((idx) => idx !== -1);
        rm.isActive = Boolean(rm.is_active);
      }

      return sendJson(res, 200, roadmaps);
    }

    // 13. POST /api/roadmaps (create roadmap + stages, or update active/stage progress)
    if (req.method === 'POST' && pathname === '/api/roadmaps') {
      const body = await readBody(req);
      const userId = body.userId || 1;
      if (!(await requireAuth(req, res, userId))) return;
      const title = String(body.title || '').trim();
      const level = body.level || 'Beginner';
      const isActive = Boolean(body.isActive);
      const stages = Array.isArray(body.stages) ? body.stages : [];
      for (const st of stages) {
        if (!st || typeof st !== 'object' || !String(st.title || '').trim()) {
          return sendJson(res, 400, { error: 'Each roadmap stage must have a non-empty title' });
        }
      }

      const skillId = await resolveSkillId(body.skillId, body.skillName || title, body.category, userId);
      if (!skillId || !title) {
        return sendJson(res, 400, { error: 'skillId (or skillName) and title are required' });
      }

      const conn = await pool.getConnection();
      let roadmapId;
      try {
        await conn.beginTransaction();
        if (isActive) {
          await conn.query('UPDATE roadmaps SET is_active = FALSE WHERE user_id = ?', [userId]);
        }

        const [existing] = await conn.query(
          'SELECT id FROM roadmaps WHERE user_id = ? AND LOWER(title) = LOWER(?) LIMIT 1',
          [userId, title]
        );

        if (existing.length > 0) {
          roadmapId = existing[0].id;
          await conn.query(
            'UPDATE roadmaps SET level = ?, is_active = ? WHERE id = ?',
            [level, isActive, roadmapId]
          );
          if (stages.length > 0) {
            const [curStages] = await conn.query(
              'SELECT COUNT(*) AS cnt FROM roadmap_stages WHERE roadmap_id = ?',
              [roadmapId]
            );
            if (Number(curStages[0].cnt || 0) === 0) {
              for (let i = 0; i < stages.length; i++) {
                const st = stages[i];
                await conn.query(
                  'INSERT INTO roadmap_stages (roadmap_id, title, description, stage_order, status) VALUES (?, ?, ?, ?, ?)',
                  [roadmapId, String(st.title).trim(), st.description || '', i + 1, st.status || (i === 0 ? 'In Progress' : 'Not Started')]
                );
              }
            }
          }
        } else {
          const [ins] = await conn.query(
            'INSERT INTO roadmaps (user_id, skill_id, title, level, progress, is_active) VALUES (?, ?, ?, ?, 0, ?)',
            [userId, skillId, title, level, isActive]
          );
          roadmapId = ins.insertId;

          for (let i = 0; i < stages.length; i++) {
            const st = stages[i];
            await conn.query(
              'INSERT INTO roadmap_stages (roadmap_id, title, description, stage_order, status) VALUES (?, ?, ?, ?, ?)',
              [roadmapId, String(st.title).trim(), st.description || '', i + 1, st.status || (i === 0 ? 'In Progress' : 'Not Started')]
            );
          }
        }
        await conn.commit();
      } catch (txErr) {
        await conn.rollback();
        throw txErr;
      } finally {
        conn.release();
      }

      return sendJson(res, 200, { success: true, roadmapId });
    }

    // 13b. DELETE /api/roadmaps (remove an enrolled roadmap + its stages for userId)
    if (req.method === 'DELETE' && pathname === '/api/roadmaps') {
      const body = await readBody(req).catch(() => ({}));
      const userId = parseInt(body.userId || url.searchParams.get('userId') || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const roadmapId = body.roadmapId || url.searchParams.get('roadmapId');
      const title = (body.title || url.searchParams.get('title') || '').trim();
      const numericId = /^\d+$/.test(String(roadmapId || '')) ? parseInt(roadmapId, 10) : null;

      let targetRows = [];
      if (numericId) {
        [targetRows] = await pool.query(
          'SELECT id FROM roadmaps WHERE user_id = ? AND id = ?',
          [userId, numericId]
        );
      }
      if (targetRows.length === 0 && title) {
        [targetRows] = await pool.query(
          'SELECT id FROM roadmaps WHERE user_id = ? AND LOWER(title) = LOWER(?)',
          [userId, title]
        );
      }
      for (const row of targetRows) {
        await pool.query('DELETE FROM roadmap_stages WHERE roadmap_id = ?', [row.id]);
        await pool.query('DELETE FROM roadmaps WHERE id = ? AND user_id = ?', [row.id, userId]);
      }
      return sendJson(res, 200, { success: true, deletedCount: targetRows.length });
    }

    // POST /api/roadmaps/stage-progress (update stage statuses & recalculate roadmap progress)
    if (req.method === 'POST' && pathname === '/api/roadmaps/stage-progress') {
      const { userId = 1, title, roadmapId, completedPhaseIndices = [] } = await readBody(req);
      if (!(await requireAuth(req, res, userId))) return;
      if (!Array.isArray(completedPhaseIndices)) {
        return sendJson(res, 400, { error: 'completedPhaseIndices must be an array' });
      }
      let targetId = null;
      if (roadmapId) {
        const [owned] = await pool.query(
          'SELECT id FROM roadmaps WHERE id = ? AND user_id = ? LIMIT 1',
          [roadmapId, userId]
        );
        if (owned.length > 0) targetId = owned[0].id;
      } else if (title) {
        const [rows] = await pool.query(
          'SELECT id FROM roadmaps WHERE user_id = ? AND LOWER(title) = LOWER(?) LIMIT 1',
          [userId, title]
        );
        if (rows.length > 0) targetId = rows[0].id;
      }
      if (!targetId) return sendJson(res, 404, { error: 'Roadmap not found' });

      const [stages] = await pool.query(
        'SELECT id FROM roadmap_stages WHERE roadmap_id = ? ORDER BY stage_order ASC',
        [targetId]
      );
      const completedSet = new Set(
        (Array.isArray(completedPhaseIndices) ? completedPhaseIndices : [])
          .map(Number)
          .filter((idx) => Number.isInteger(idx) && idx >= 0 && idx < stages.length)
      );
      for (let i = 0; i < stages.length; i++) {
        const status = completedSet.has(i) ? 'Completed' : 'Not Started';
        await pool.query('UPDATE roadmap_stages SET status = ? WHERE id = ?', [status, stages[i].id]);
      }

      const pct = stages.length > 0 ? Math.min(100, Math.round((completedSet.size / stages.length) * 100)) : 0;
      await pool.query('UPDATE roadmaps SET progress = ? WHERE id = ?', [pct, targetId]);

      return sendJson(res, 200, { success: true, progress: pct });
    }

    // 14a. GET /api/assessments/by-skill?skillName=... (returns full MCQ bank formatted for QuizScreen)
    if (req.method === 'GET' && pathname === '/api/assessments/by-skill') {
      const skillName = (url.searchParams.get('skillName') || '').trim();
      if (!skillName) {
        return sendJson(res, 400, { error: 'skillName query parameter is required' });
      }
      let [skills] = await pool.query(
        'SELECT id, skill_name FROM skills WHERE LOWER(skill_name) = LOWER(?) LIMIT 1',
        [skillName]
      );
      if (skills.length === 0) {
        [skills] = await pool.query(
          'SELECT id, skill_name FROM skills WHERE LOWER(skill_name) LIKE LOWER(?) LIMIT 1',
          [`%${skillName}%`]
        );
      }
      if (skills.length === 0) return sendJson(res, 200, []);

      const [rows] = await pool.query(
        'SELECT id, skill_id, question, option_a, option_b, option_c, option_d, correct_answer, difficulty, topic, explanation FROM assessments WHERE skill_id = ?',
        [skills[0].id]
      );
      const letterToIndex = { A: 0, B: 1, C: 2, D: 3 };
      const seenQuestions = new Set();
      const formatted = [];
      for (const r of rows) {
        const key = String(r.question || '').trim().toLowerCase();
        if (!key || seenQuestions.has(key)) continue;
        seenQuestions.add(key);
        formatted.push({
          id: String(r.id),
          question: r.question,
          options: [r.option_a, r.option_b, r.option_c, r.option_d],
          correctOptionIndex: letterToIndex[String(r.correct_answer || 'A').toUpperCase()] ?? 0,
          difficulty: String(r.difficulty || 'Easy').toLowerCase(),
          topic: r.topic || skills[0].skill_name,
          explanation: r.explanation || '',
        });
      }
      return sendJson(res, 200, formatted);
    }

    // 14. GET /api/assessments/:skillId (never expose correct_answer)
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'assessments' && /^\d+$/.test(parts[2] || '')) {
      const skillId = parseInt(parts[2], 10);
      const [rows] = await pool.query(
        'SELECT id, skill_id, question, option_a, option_b, option_c, option_d, difficulty FROM assessments WHERE skill_id = ?',
        [skillId]
      );
      return sendJson(res, 200, rows);
    }

    // 15. POST /api/assessments/submit (grades answers server-side if provided, or stores evaluated result; preserves history)
    if (req.method === 'POST' && pathname === '/api/assessments/submit') {
      const body = await readBody(req);
      const userId = body.userId || 1;
      if (!(await requireAuth(req, res, userId))) return;
      const skillId = await resolveSkillId(body.skillId, body.title, body.category);

      if (!skillId) {
        return sendJson(res, 400, { error: 'skillId or title is required' });
      }

      let score = Number(body.score ?? body.earnedPoints ?? 0);
      let totalScore = Number(body.totalScore ?? body.totalPoints ?? 0);
      let percentage = Number(body.percentage ?? body.scorePercentage ?? 0);
      let level = body.level || 'Beginner';

      if (
        !Number.isFinite(score) ||
        !Number.isFinite(totalScore) ||
        !Number.isFinite(percentage) ||
        score < 0 ||
        totalScore < 0 ||
        percentage < 0 ||
        percentage > 100
      ) {
        return sendJson(res, 400, { error: 'Invalid score or percentage range (must be 0-100).' });
      }

      if (body.answers && typeof body.answers === 'object') {
        const [questions] = await pool.query(
          'SELECT id, correct_answer FROM assessments WHERE skill_id = ?',
          [skillId]
        );
        totalScore = questions.length;
        score = questions.filter(
          (q) =>
            String(body.answers[String(q.id)] || '').toUpperCase() ===
            String(q.correct_answer).toUpperCase()
        ).length;
        percentage = totalScore > 0 ? Number(((score / totalScore) * 100).toFixed(2)) : 0;
        level = percentage >= 80 ? 'Advanced' : percentage >= 50 ? 'Intermediate' : 'Beginner';
      }

      const detailsJson =
        body.details && typeof body.details === 'object'
          ? JSON.stringify(body.details).slice(0, 65000)
          : null;

      const [ins] = await pool.query(
        `INSERT INTO assessment_results (user_id, skill_id, score, total_score, percentage, level, details_json)
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [userId, skillId, score, totalScore, percentage, level, detailsJson]
      );

      return sendJson(res, 201, {
        success: true,
        id: ins.insertId,
        score,
        totalScore,
        percentage,
        level,
      });
    }

    // 16. GET /api/assessment-results/:userId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'assessment-results') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const [rows] = await pool.query(
        `SELECT ar.*, s.skill_name, s.category
         FROM assessment_results ar
         JOIN skills s ON s.id = ar.skill_id
         WHERE ar.user_id = ?
         ORDER BY ar.completed_at DESC`,
        [userId]
      );
      return sendJson(res, 200, rows);
    }

    // 16b. DELETE /api/assessment-results (clears all or skill-specific assessment results & reports)
    if (req.method === 'DELETE' && pathname === '/api/assessment-results') {
      const body = await readBody(req).catch(() => ({}));
      const userId = parseInt(body.userId || url.searchParams.get('userId') || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const title = String(body.title || url.searchParams.get('title') || '').trim();
      if (title) {
        const [skills] = await pool.query(
          'SELECT id FROM skills WHERE LOWER(skill_name) = LOWER(?)',
          [title]
        );
        for (const sk of skills) {
          await pool.query(
            'DELETE FROM assessment_results WHERE user_id = ? AND skill_id = ?',
            [userId, sk.id]
          );
        }
        try {
          await pool.query(
            'DELETE FROM quiz_reports WHERE user_id = ? AND LOWER(subject_name) = LOWER(?)',
            [userId, title]
          );
        } catch (err) {
          if (!err || err.code !== 'ER_NO_SUCH_TABLE') throw err;
        }
      } else {
        await pool.query('DELETE FROM assessment_results WHERE user_id = ?', [userId]);
        try {
          await pool.query('DELETE FROM quiz_reports WHERE user_id = ?', [userId]);
        } catch (err) {
          if (!err || err.code !== 'ER_NO_SUCH_TABLE') throw err;
        }
      }
      return sendJson(res, 200, { success: true });
    }

    // 17. POST /api/progress
    if (req.method === 'POST' && pathname === '/api/progress') {
      const { userId = 1, lessonId, completed = false, progressPercentage = 0, lastPosition = 0 } =
        await readBody(req);
      if (!(await requireAuth(req, res, userId))) return;
      if (!lessonId) return sendJson(res, 400, { error: 'lessonId is required' });
      const [lessonRows] = await pool.query('SELECT id FROM lessons WHERE id = ? LIMIT 1', [lessonId]);
      if (lessonRows.length === 0) {
        return sendJson(res, 404, { error: 'Lesson not found' });
      }

      await pool.query(
        `INSERT INTO learning_progress (user_id, lesson_id, completed, progress_percentage, last_position)
         VALUES (?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           completed = VALUES(completed),
           progress_percentage = VALUES(progress_percentage),
           last_position = VALUES(last_position)`,
        [userId, lessonId, Boolean(completed), progressPercentage, lastPosition]
      );
      return sendJson(res, 200, { success: true });
    }

    // 18. GET /api/progress/:userId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'progress') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const [rows] = await pool.query(
        `SELECT lp.*, l.title AS lesson_title, l.course_id
         FROM learning_progress lp
         JOIN lessons l ON l.id = lp.lesson_id
         WHERE lp.user_id = ?
         ORDER BY lp.updated_at DESC`,
        [userId]
      );
      return sendJson(res, 200, rows);
    }

    // 19. GET /api/projects/:userId
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'projects') {
      const userId = parseInt(parts[2] || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const [rows] = await pool.query(
        'SELECT * FROM projects WHERE user_id = ? ORDER BY id DESC',
        [userId]
      );
      return sendJson(res, 200, rows);
    }

    // 20. POST /api/projects
    if (req.method === 'POST' && pathname === '/api/projects') {
      const { userId = 1, roadmapId, title, description = '', status = 'Not Started' } =
        await readBody(req);
      if (!(await requireAuth(req, res, userId))) return;
      if (!roadmapId || !title) {
        return sendJson(res, 400, { error: 'roadmapId and title are required' });
      }
      const [owned] = await pool.query(
        'SELECT id FROM roadmaps WHERE id = ? AND user_id = ? LIMIT 1',
        [roadmapId, userId]
      );
      if (owned.length === 0) {
        return sendJson(res, 404, { error: 'Roadmap not found' });
      }
      const completedAt = status === 'Completed' ? new Date() : null;
      const [ins] = await pool.query(
        'INSERT INTO projects (user_id, roadmap_id, title, description, status, completed_at) VALUES (?, ?, ?, ?, ?, ?)',
        [userId, roadmapId, title, description, status, completedAt]
      );
      return sendJson(res, 201, { success: true, id: ins.insertId });
    }

    // 21. GET /api/daily-practice?userId=...&date=YYYY-MM-DD
    if (req.method === 'GET' && pathname === '/api/daily-practice') {
      const userId = parseInt(url.searchParams.get('userId') || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const practiceDate = toIsoDateOnly(url.searchParams.get('date')) || toIsoDateOnly(new Date());

      const [roadmaps] = await pool.query(
        `SELECT r.id AS roadmap_id, r.skill_id, r.title, r.level, r.progress AS progress_percentage,
                s.skill_name, s.category
         FROM roadmaps r
         LEFT JOIN skills s ON s.id = r.skill_id
         WHERE r.user_id = ?
         ORDER BY r.is_active DESC, r.created_at ASC`,
        [userId]
      );

      const subjectsPayload = [];
      for (const rm of roadmaps) {
        const subjectId =
          rm.skill_id || (await resolveSkillId(null, rm.title, rm.category || 'General'));
        if (!subjectId) continue;

        const [stages] = await pool.query(
          `SELECT title, status FROM roadmap_stages WHERE roadmap_id = ? ORDER BY stage_order ASC`,
          [rm.roadmap_id]
        );
        const activeStage =
          stages.find((st) => st.status === 'In Progress') ||
          stages.find((st) => st.status !== 'Completed') ||
          stages[0];
        const currentTopic = activeStage?.title || rm.skill_name || rm.title;

        // Determine allowed difficulties based on roadmap progress (prevent Hard before later stages)
        const pct = Number(rm.progress_percentage || 0);
        const allowedDiffs = pct >= 60 ? ['Easy', 'Medium', 'Hard'] : ['Easy', 'Medium'];

        let [assigned] = await pool.query(
          `SELECT dpq.question_id, dpq.topic_title, dpq.difficulty,
                  a.question, a.option_a, a.option_b, a.option_c, a.option_d,
                  a.correct_answer, a.explanation
           FROM daily_practice_questions dpq
           JOIN assessments a ON a.id = dpq.question_id
           WHERE dpq.subject_id = ? AND dpq.practice_date = ?
           ORDER BY dpq.id ASC
           LIMIT 3`,
          [subjectId, practiceDate]
        );

        if (assigned.length < 3) {
          const [poolRows] = await pool.query(
            `SELECT id, question, option_a, option_b, option_c, option_d,
                    correct_answer, difficulty, topic, explanation
             FROM assessments
             WHERE skill_id = ? AND difficulty IN (?)
             ORDER BY RAND()
             LIMIT 3`,
            [subjectId, allowedDiffs]
          );
          for (const q of poolRows) {
            await pool.query(
              `INSERT IGNORE INTO daily_practice_questions
               (subject_id, topic_title, question_id, difficulty, practice_date)
               VALUES (?, ?, ?, ?, ?)`,
              [subjectId, q.topic || currentTopic, q.id, q.difficulty || 'Easy', practiceDate]
            );
          }
          [assigned] = await pool.query(
            `SELECT dpq.question_id, dpq.topic_title, dpq.difficulty,
                    a.question, a.option_a, a.option_b, a.option_c, a.option_d,
                    a.correct_answer, a.explanation
             FROM daily_practice_questions dpq
             JOIN assessments a ON a.id = dpq.question_id
             WHERE dpq.subject_id = ? AND dpq.practice_date = ?
             ORDER BY dpq.id ASC
             LIMIT 3`,
            [subjectId, practiceDate]
          );
        }

        const [attempts] = await pool.query(
          `SELECT question_id, submitted_answer, is_correct
           FROM daily_question_attempts
           WHERE user_id = ? AND subject_id = ? AND practice_date = ?`,
          [userId, subjectId, practiceDate]
        );
        const attemptMap = new Map(attempts.map((a) => [Number(a.question_id), a]));
        const letterToIndex = { A: 0, B: 1, C: 2, D: 3 };

        const questions = assigned.map((r) => {
          const att = attemptMap.get(Number(r.question_id));
          return {
            id: String(r.question_id),
            question: r.question,
            options: [r.option_a, r.option_b, r.option_c, r.option_d],
            correctOptionIndex: letterToIndex[String(r.correct_answer || 'A').toUpperCase()] ?? 0,
            difficulty: String(r.difficulty || 'Easy'),
            topic: r.topic_title || currentTopic,
            explanation: r.explanation || '',
            attempted: Boolean(att),
            submittedAnswer: att ? att.submitted_answer : null,
            isCorrect: att ? Boolean(att.is_correct) : null,
          };
        });

        subjectsPayload.push({
          subjectId,
          subjectName: rm.skill_name || rm.title,
          category: rm.category || 'General',
          currentTopic,
          progressPercentage: pct,
          attemptedCount: attempts.length,
          totalQuestions: questions.length || 3,
          questions,
        });
      }

      const [actRows] = await pool.query(
        `SELECT activity_date, total_attempts, correct_attempts
         FROM daily_practice_activity
         WHERE user_id = ? AND activity_date <= ?
         ORDER BY activity_date ASC`,
        [userId, practiceDate]
      );
      const ascDates = actRows.map((r) => toIsoDateOnly(r.activity_date)).filter(Boolean);
      const streak = computeStreaksFromSortedAscDates(ascDates, practiceDate);
      const totalAttempts = actRows.reduce((s, r) => s + Number(r.total_attempts || 0), 0);

      const [badgeRows] = await pool.query(
        `SELECT badge_type, earned_at FROM user_achievement_badges WHERE user_id = ? ORDER BY earned_at ASC`,
        [userId]
      );

      return sendJson(res, 200, {
        date: practiceDate,
        subjects: subjectsPayload,
        streak: {
          currentStreak: streak.currentStreak,
          longestStreak: streak.longestStreak,
          lastActivityDate: streak.lastActivityDate,
          totalActiveDays: ascDates.length,
          totalAttempts,
        },
        badges: badgeRows.map((b) => ({
          badgeType: b.badge_type,
          earnedAt: b.earned_at,
        })),
      });
    }

    // 22. POST /api/daily-practice/attempt
    if (req.method === 'POST' && pathname === '/api/daily-practice/attempt') {
      const body = await readBody(req);
      const userId = parseInt(body.userId || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;

      const subjectId = body.subjectId ? Number(body.subjectId) : null;
      const subjectName = String(body.subjectName || '').trim();
      const questionId = parseInt(body.questionId || '0', 10);
      const submittedAnswer = String(body.submittedAnswer ?? '').trim();
      if (body.activityDate !== undefined && !toIsoDateOnly(body.activityDate)) {
        return sendJson(res, 400, { error: 'activityDate must be YYYY-MM-DD' });
      }
      const activityDate = toIsoDateOnly(body.activityDate) || toIsoDateOnly(new Date());

      if (!Number.isInteger(questionId) || questionId <= 0) {
        return sendJson(res, 400, { error: 'Valid questionId (> 0) is required' });
      }
      const maxAllowed = new Date(Date.now() + 86400000).toISOString().slice(0, 10);
      if (activityDate > maxAllowed) {
        return sendJson(res, 400, { error: 'Future dates are not allowed' });
      }
      if (!submittedAnswer) {
        return sendJson(res, 400, { error: 'submittedAnswer is required' });
      }

      if (subjectId !== null) {
        const [skCheck] = await pool.query('SELECT id FROM skills WHERE id = ? LIMIT 1', [subjectId]);
        if (skCheck.length === 0) {
          return sendJson(res, 400, { error: 'Subject does not exist' });
        }
      }
      const resolvedSkillId = await resolveSkillId(subjectId, subjectName, 'General', userId);
      if (!resolvedSkillId) {
        return sendJson(res, 400, { error: 'Valid subjectId or subjectName is required' });
      }

      let isCorrect = Boolean(body.isCorrect);
      const [qRows] = await pool.query(
        'SELECT skill_id, correct_answer, option_a, option_b, option_c, option_d FROM assessments WHERE id = ? LIMIT 1',
        [questionId]
      );
      if (qRows.length > 0) {
        if (Number(qRows[0].skill_id) !== Number(resolvedSkillId)) {
          return sendJson(res, 400, { error: 'Question does not belong to this subject' });
        }
        const letter = String(qRows[0].correct_answer || 'A').toUpperCase();
        const idxMap = { A: '0', B: '1', C: '2', D: '3' };
        const textMap = {
          A: qRows[0].option_a,
          B: qRows[0].option_b,
          C: qRows[0].option_c,
          D: qRows[0].option_d,
        };
        isCorrect =
          submittedAnswer.toUpperCase() === letter ||
          submittedAnswer === idxMap[letter] ||
          submittedAnswer === String(textMap[letter] || '').trim();
      } else if (questionId < 100000) {
        return sendJson(res, 400, { error: 'Question not found' });
      }

      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();

        const [existingAttempt] = await conn.query(
          `SELECT id, is_correct FROM daily_question_attempts
           WHERE user_id = ? AND subject_id = ? AND practice_date = ? AND question_id = ?
           LIMIT 1`,
          [userId, resolvedSkillId, activityDate, questionId]
        );
        const alreadyAttempted = existingAttempt.length > 0;

        await conn.query(
          `INSERT INTO daily_question_attempts
           (user_id, subject_id, question_id, submitted_answer, is_correct, practice_date)
           VALUES (?, ?, ?, ?, ?, ?)
           ON DUPLICATE KEY UPDATE
             submitted_answer = VALUES(submitted_answer),
             is_correct = VALUES(is_correct)`,
          [userId, resolvedSkillId, questionId, submittedAnswer.slice(0, 255), isCorrect ? 1 : 0, activityDate]
        );

        const [actRows] = await conn.query(
          `SELECT id, total_attempts, correct_attempts, subjects_practised
           FROM daily_practice_activity
           WHERE user_id = ? AND activity_date = ?
           LIMIT 1`,
          [userId, activityDate]
        );

        const displayName = subjectName || 'Practice';
        if (actRows.length === 0) {
          await conn.query(
            `INSERT INTO daily_practice_activity
             (user_id, activity_date, total_attempts, correct_attempts, subjects_practised)
             VALUES (?, ?, 1, ?, ?)`,
            [userId, activityDate, isCorrect ? 1 : 0, JSON.stringify([displayName])]
          );
        } else {
          let prevSubjects = [];
          try {
            prevSubjects = JSON.parse(actRows[0].subjects_practised || '[]');
          } catch {}
          if (!prevSubjects.includes(displayName)) prevSubjects.push(displayName);
          const addAttempt = alreadyAttempted ? 0 : 1;
          const addCorrect = !alreadyAttempted && isCorrect ? 1 : 0;
          await conn.query(
            `UPDATE daily_practice_activity
             SET total_attempts = total_attempts + ?,
                 correct_attempts = correct_attempts + ?,
                 subjects_practised = ?
             WHERE id = ?`,
            [addAttempt, addCorrect, JSON.stringify(prevSubjects), actRows[0].id]
          );
        }

        const [allActDates] = await conn.query(
          `SELECT activity_date, total_attempts FROM daily_practice_activity
           WHERE user_id = ? AND activity_date <= ?
           ORDER BY activity_date ASC`,
          [userId, activityDate]
        );
        const ascDates = allActDates.map((r) => toIsoDateOnly(r.activity_date)).filter(Boolean);
        const streak = computeStreaksFromSortedAscDates(ascDates, activityDate);

        const [prevStreakRows] = await conn.query(
          'SELECT longest_streak FROM user_streaks WHERE user_id = ? LIMIT 1',
          [userId]
        );
        const finalLongest = Math.max(
          streak.longestStreak,
          prevStreakRows.length > 0 ? Number(prevStreakRows[0].longest_streak || 0) : 0
        );

        await conn.query(
          `INSERT INTO user_streaks (user_id, current_streak, longest_streak, last_activity_date)
           VALUES (?, ?, ?, ?)
           ON DUPLICATE KEY UPDATE
             current_streak = VALUES(current_streak),
             longest_streak = VALUES(longest_streak),
             last_activity_date = VALUES(last_activity_date)`,
          [userId, streak.currentStreak, finalLongest, streak.lastActivityDate]
        );

        const newlyUnlockedBadges = [];
        for (const milestone of [7, 15, 30]) {
          if (streak.currentStreak >= milestone) {
            const badgeType = `streak_${milestone}`;
            const [insBadge] = await conn.query(
              `INSERT IGNORE INTO user_achievement_badges (user_id, badge_type) VALUES (?, ?)`,
              [userId, badgeType]
            );
            if (insBadge.affectedRows > 0) {
              newlyUnlockedBadges.push(badgeType);
            }
          }
        }

        await conn.commit();

        const [badges] = await conn.query(
          `SELECT badge_type, earned_at FROM user_achievement_badges WHERE user_id = ? ORDER BY earned_at ASC`,
          [userId]
        );

        return sendJson(res, 200, {
          success: true,
          isCorrect,
          streak: {
            currentStreak: streak.currentStreak,
            longestStreak: finalLongest,
            lastActivityDate: streak.lastActivityDate,
            totalActiveDays: ascDates.length,
            totalAttempts: allActDates.reduce((s, r) => s + Number(r.total_attempts || 0), 0),
          },
          newlyUnlockedBadges,
          badges: badges.map((b) => ({ badgeType: b.badge_type, earnedAt: b.earned_at })),
        });
      } catch (txErr) {
        await conn.rollback();
        throw txErr;
      } finally {
        conn.release();
      }
    }

    // 23. GET /api/daily-practice/calendar?userId=...&month=YYYY-MM
    if (req.method === 'GET' && pathname === '/api/daily-practice/calendar') {
      const userId = parseInt(url.searchParams.get('userId') || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const month = (url.searchParams.get('month') || new Date().toISOString().slice(0, 7)).trim();
      if (!/^\d{4}-\d{2}$/.test(month)) {
        return sendJson(res, 400, { error: 'month must be YYYY-MM' });
      }
      const startDate = `${month}-01`;
      const [y, m] = month.split('-').map(Number);
      if (m < 1 || m > 12) {
        return sendJson(res, 400, { error: 'month must be between 01 and 12' });
      }
      const endDate = new Date(Date.UTC(y, m, 0)).toISOString().slice(0, 10);

      const [rows] = await pool.query(
        `SELECT activity_date, total_attempts, correct_attempts, subjects_practised
         FROM daily_practice_activity
         WHERE user_id = ? AND activity_date BETWEEN ? AND ?
         ORDER BY activity_date ASC`,
        [userId, startDate, endDate]
      );

      const days = rows.map((r) => {
        let subjects = [];
        try {
          subjects = JSON.parse(r.subjects_practised || '[]');
        } catch {}
        const total = Number(r.total_attempts || 0);
        const correct = Number(r.correct_attempts || 0);
        return {
          date: toIsoDateOnly(r.activity_date),
          totalAttempts: total,
          correctAttempts: correct,
          incorrectAttempts: Math.max(0, total - correct),
          subjectsPractised: subjects,
        };
      });

      return sendJson(res, 200, { month, days });
    }

    // 24. POST /api/assessments/report (save generated Quiz PDF report data to TiDB)
    if (req.method === 'POST' && pathname === '/api/assessments/report') {
      const body = await readBody(req);
      const userId = parseInt(body.userId || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;

      const subjectName = String(body.subjectName || '').trim();
      if (!subjectName) {
        return sendJson(res, 400, { error: 'subjectName is required' });
      }
      const skillId = await resolveSkillId(body.skillId, subjectName, body.category || 'General');
      if (!skillId) {
        return sendJson(res, 400, { error: 'Could not resolve skillId' });
      }

      await pool.query(
        `INSERT INTO quiz_reports
         (user_id, skill_id, subject_name, score_percentage, earned_points, total_points, level_name, report_json)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           subject_name = VALUES(subject_name),
           score_percentage = VALUES(score_percentage),
           earned_points = VALUES(earned_points),
           total_points = VALUES(total_points),
           level_name = VALUES(level_name),
           report_json = VALUES(report_json)`,
        [
          userId,
          skillId,
          subjectName,
          Number(body.scorePercentage || 0),
          Number(body.earnedPoints || 0),
          Number(body.totalPoints || 0),
          String(body.level || 'Beginner'),
          JSON.stringify(body.report || {}),
        ]
      );
      return sendJson(res, 200, { success: true });
    }

    // 25. GET /api/assessments/report?userId=...&subjectName=...
    if (req.method === 'GET' && pathname === '/api/assessments/report') {
      const userId = parseInt(url.searchParams.get('userId') || '1', 10);
      if (!(await requireAuth(req, res, userId))) return;
      const subjectName = (url.searchParams.get('subjectName') || '').trim();
      if (!subjectName) {
        const [rows] = await pool.query(
          'SELECT subject_name, score_percentage, earned_points, total_points, level_name, report_json, updated_at FROM quiz_reports WHERE user_id = ? ORDER BY updated_at DESC',
          [userId]
        );
        return sendJson(res, 200, rows);
      }
      const [rows] = await pool.query(
        'SELECT subject_name, score_percentage, earned_points, total_points, level_name, report_json, updated_at FROM quiz_reports WHERE user_id = ? AND LOWER(subject_name) = LOWER(?) LIMIT 1',
        [userId, subjectName]
      );
      if (rows.length === 0) return sendJson(res, 404, { error: 'Report not found' });
      return sendJson(res, 200, rows[0]);
    }

    return sendJson(res, 404, { error: 'Endpoint not found' });
  } catch (err) {
    if (err && err.code === 'ER_DUP_ENTRY') {
      return sendJson(res, 409, { error: 'A record with this value already exists.' });
    }
    if (err && err.code === 'ER_DATA_TOO_LONG') {
      return sendJson(res, 400, { error: 'Input value is too long.' });
    }
    const status = err?.statusCode || 500;
    console.error(`[API Error] ${req.method} ${pathname}:`, err.message);
    return sendJson(res, status, {
      error: status >= 500 ? 'Internal server error' : err.message,
    });
  }
});

server.listen(PORT, '0.0.0.0', async () => {
  const lanIp = getLanIp();
  console.log(`===============================================`);
  console.log(`Learning Roadmap Backend running on port ${PORT}`);
  console.log(`Local:  http://localhost:${PORT}/api/health`);
  console.log(`Mobile: http://${lanIp}:${PORT}/api/health`);
  console.log(`===============================================`);
  await testConnection();
  try {
    await ensureUsersTokenVersionColumn();
    await ensurePasswordResetsTable();
    await ensureUserSettingsColumns();
    await ensureAssessmentsColumns();
    await ensureDailyPracticeTables();
  } catch (err) {
    console.error('[DB] Failed startup schema check:', err.message);
  }
});
