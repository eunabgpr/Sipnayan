# Sipnayan Server (MySQL + Node)

Quick scaffold to run a small auth API locally using MySQL.

Setup

1. Install MySQL and open MySQL Workbench.
2. Run the SQL in `server/db/init.sql` to create the database and table.
3. Copy `.env.example` to `.env` and set DB credentials.
4. From `server/` run:

```bash
npm install
npm run seed   # seeds 5 users with password 'password123'
npm start
```

API

- `POST /login` { email, password } → { token, user }

Security

- `seed.js` hashes passwords with bcrypt before inserting. Do not store plaintext passwords in production.
- Use HTTPS and secure JWT secret in production.
