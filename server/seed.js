/* Seed script: connects to MySQL and inserts 5 users with bcrypt-hashed passwords.
   Usage:
     cp .env.example .env   (edit DB credentials)
     npm install
     node seed.js
*/

require('dotenv').config();
const mysql = require('mysql2/promise');
const bcrypt = require('bcrypt');

const USERS = [
  { email: 'student1@example.com', password: 'password123', name: 'Student One', xp: 10 },
  { email: 'student2@example.com', password: 'password123', name: 'Student Two', xp: 20 },
  { email: 'student3@example.com', password: 'password123', name: 'Student Three', xp: 30 },
  { email: 'student4@example.com', password: 'password123', name: 'Student Four', xp: 40 },
  { email: 'student5@example.com', password: 'password123', name: 'Student Five', xp: 50 },
];

async function main() {
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: process.env.DB_PORT ? parseInt(process.env.DB_PORT) : 3306,
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'sipnayan_db',
    multipleStatements: true,
  });

  console.log('Connected to MySQL');

  // ensure table exists
  const initSql = `
    CREATE TABLE IF NOT EXISTS users (
      id INT AUTO_INCREMENT PRIMARY KEY,
      email VARCHAR(255) NOT NULL UNIQUE,
      password VARCHAR(255) NOT NULL,
      name VARCHAR(255) NOT NULL,
      xp INT NOT NULL DEFAULT 0,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );
  `;
  await conn.query(initSql);

  for (const u of USERS) {
    const hash = await bcrypt.hash(u.password, 10);
    try {
      await conn.query('INSERT INTO users (email, password, name, xp) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE password=VALUES(password), name=VALUES(name), xp=VALUES(xp)', [u.email, hash, u.name, u.xp]);
      console.log('Upserted', u.email);
    } catch (e) {
      console.error('Error inserting', u.email, e);
    }
  }

  await conn.end();
  console.log('Done.');
}

main().catch(err => { console.error(err); process.exit(1); });
