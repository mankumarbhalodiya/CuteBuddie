const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');

// Load .env using Node 24's built-in loader (safe in cloud where env vars are injected)
const envPath = path.join(__dirname, '.env');
if (fs.existsSync(envPath) && typeof process.loadEnvFile === 'function') {
  try {
    process.loadEnvFile(envPath);
  } catch (_) {}
}

// Supports cloud connection strings (DATABASE_URL / MYSQL_URL) or individual DB_* vars
const connectionUrl = process.env.DATABASE_URL || process.env.MYSQL_URL;
const useSsl = process.env.DB_SSL === 'true';

const dbConfig = connectionUrl
  ? {
      uri: connectionUrl,
      ...(useSsl ? { ssl: { rejectUnauthorized: false } } : {}),
    }
  : {
      host: process.env.DB_HOST || 'localhost',
      user: process.env.DB_USER || 'root',
      password: process.env.DB_PASSWORD || '',
      database: process.env.DB_NAME || 'learning_roadmap_db',
      port: parseInt(process.env.DB_PORT || '3306', 10),
      allowPublicKeyRetrieval: true,
      ...(useSsl ? { ssl: { rejectUnauthorized: false } } : {}),
    };

const pool = connectionUrl
  ? mysql.createPool(connectionUrl)
  : mysql.createPool({
      ...dbConfig,
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0,
    });

async function testConnection() {
  try {
    const conn = await pool.getConnection();
    console.log(`[MySQL] Connected to ${process.env.DB_NAME || 'database'}`);
    conn.release();
    return true;
  } catch (err) {
    console.error('[MySQL] Connection error:', err.message);
    return false;
  }
}

async function initDatabase() {
  let conn;
  try {
    conn = connectionUrl
      ? await mysql.createConnection({ uri: connectionUrl, multipleStatements: true })
      : await mysql.createConnection({
          host: dbConfig.host,
          user: dbConfig.user,
          password: dbConfig.password,
          port: dbConfig.port,
          allowPublicKeyRetrieval: true,
          multipleStatements: true,
        });
    const sql = fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf-8');
    await conn.query(sql);
    console.log('[MySQL] Database & realistic seed data initialized!');
  } catch (err) {
    console.error('[MySQL] Init failed:', err.message);
    process.exitCode = 1;
  } finally {
    if (conn) await conn.end();
  }
}

if (require.main === module && process.argv.includes('--init')) {
  initDatabase();
}

module.exports = { pool, testConnection, initDatabase };
