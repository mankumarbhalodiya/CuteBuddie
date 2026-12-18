const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

async function initDatabase() {
  console.log('Connecting to MySQL to initialize database...');

  let connection;
  try {
    // Connect without database selected first
    connection = await mysql.createConnection({
      host: process.env.DB_HOST || 'localhost',
      user: process.env.DB_USER || 'root',
      password: process.env.DB_PASSWORD || '',
      port: parseInt(process.env.DB_PORT || '3306', 10),
      multipleStatements: true,
    });

    const schemaSql = fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf-8');
    console.log('Executing schema.sql...');
    await connection.query(schemaSql);
    console.log('✅ Database and tables created successfully!');
  } catch (error) {
    console.error('\n❌ Failed to initialize database:');
    console.error(`   ${error.message}\n`);
  } finally {
    if (connection) {
      await connection.end();
    }
  }
}

initDatabase();
