require('dotenv').config({ path: process.env.ENV_FILE || require('node:path').join(__dirname, '../.env') });
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const mysql = require('mysql2/promise');

// The first four migrations predate tracking. Baseline only a checked schema.
const legacy = {
  '001_users.sql': { users: ['id', 'name', 'email', 'phone', 'password_hash', 'district', 'role', 'is_banned', 'email_verified', 'created_at', 'updated_at'] },
  '002_role_change_requests.sql': { role_change_requests: ['id', 'user_id', 'requested_role', 'status', 'created_at', 'updated_at'] },
  '003_posts.sql': { posts: ['id', 'user_id', 'content', 'created_at', 'updated_at'], post_images: ['id', 'post_id', 'filename', 'display_order'], post_likes: ['post_id', 'user_id'], comments: ['id', 'post_id', 'user_id', 'content', 'created_at'] },
  '004_comment_replies.sql': { comments: ['parent_comment_id'] },
};

async function main() {
  const args = process.argv.slice(2);
  if (args.includes('--help')) { console.log('Usage: node scripts/migrate.js [--baseline-existing]'); return; }
  if (args.some(arg => arg !== '--baseline-existing')) throw new Error('Unknown migration option');
  const connection = await mysql.createConnection({
    ...require('../src/db/config').databaseConfig(), multipleStatements: true,
  });
  try {
    const [[lock]] = await connection.query("SELECT GET_LOCK('khet_khamar_migrations', 10) AS acquired");
    if (!lock.acquired) throw new Error('Another migration is running');
    const [[server]] = await connection.query('SELECT VERSION() AS version');
    const isTiDB = /tidb/i.test(server.version);
    await connection.query('CREATE TABLE IF NOT EXISTS schema_migrations (name VARCHAR(150) PRIMARY KEY, checksum CHAR(64) NOT NULL, applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)');
    const [applied] = await connection.query('SELECT name, checksum FROM schema_migrations');
    const known = new Map(applied.map(r => [r.name, r.checksum]));
    const directory = path.join(__dirname, '../src/db/migrations');
    const files = fs.readdirSync(directory).filter(f => f.endsWith('.sql')).sort();
    const baseline = process.argv.includes('--baseline-existing');
    if (baseline) {
      // Validate every legacy object before recording any of the baseline.
      for (const tables of Object.values(legacy)) {
        for (const [table, columns] of Object.entries(tables)) {
          const [found] = await connection.query('SELECT COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?', [table]);
          const names = new Set(found.map(c => c.COLUMN_NAME));
          if (columns.some(c => !names.has(c))) throw new Error(`Cannot baseline: missing columns in ${table}`);
        }
      }
      const [[parent]] = await connection.query("SELECT COUNT(*) AS n FROM information_schema.KEY_COLUMN_USAGE WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'comments' AND COLUMN_NAME = 'parent_comment_id' AND REFERENCED_TABLE_NAME = 'comments'");
      if (!parent.n) throw new Error('Cannot baseline: missing comment reply foreign key');
    }
    for (const name of files) {
      const sql = fs.readFileSync(path.join(directory, name), 'utf8');
      const hash = crypto.createHash('sha256').update(sql.replace(/\r\n/g, '\n')).digest('hex');
      if (known.has(name)) {
        if (known.get(name) !== hash) throw new Error(`Applied migration changed: ${name}`);
        continue;
      }
      if (baseline && legacy[name]) console.log(`Baseline: ${name}`);
      else {
        console.log(`Applying: ${name}`);
        const handled = isTiDB && await require('./tidb-migrations').applyTiDBMigration(connection, name, sql);
        if (!handled) await connection.query(sql);
      }
      await connection.query('INSERT INTO schema_migrations (name, checksum) VALUES (?, ?)', [name, hash]);
    }
    console.log('Database migrations are current.');
  } finally {
    await connection.query("SELECT RELEASE_LOCK('khet_khamar_migrations')").catch(() => {});
    await connection.end();
  }
}
main().catch(error => { console.error(error.code || error.message); process.exitCode = 1; });
