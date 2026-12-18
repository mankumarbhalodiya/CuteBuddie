const mysql = require('mysql2/promise');
require('dotenv').config();

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'learning_roadmap_db',
  port: parseInt(process.env.DB_PORT || '3306', 10),
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

async function testConnection() {
  try {
    const connection = await pool.getConnection();
    console.log(`[MySQL] Successfully connected to database: ${process.env.DB_NAME || 'learning_roadmap_db'}`);
    connection.release();
    return true;
  } catch (error) {
    console.error('[MySQL] Connection error:', error.message);
    console.warn('[MySQL] Please ensure MySQL is running and credentials in backend/.env are correct.');
    return false;
  }
}

module.exports = {
  pool,
  testConnection,
};
