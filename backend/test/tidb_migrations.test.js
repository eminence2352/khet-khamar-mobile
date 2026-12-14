const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');
const { applyTiDBMigration } = require('../scripts/tidb-migrations');
require('dotenv').config({ path: path.join(__dirname, '../.env') });
test('TiDB compatibility resumes partial 009 and reruns 011 without deleting data', async () => {
  assert.ok(['localhost', '127.0.0.1', '::1'].includes(process.env.DB_HOST || 'localhost'));
  const name = `khet_verify_${Date.now()}`;
  const db = await mysql.createConnection({ host: process.env.DB_HOST || 'localhost',
    port: process.env.DB_PORT || 3306, user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '', multipleStatements: true });
  let created = false;
  try {
    await db.query(`CREATE DATABASE ${name}`); created = true;
    await db.query(`USE ${name}`);
    const dir = path.join(__dirname, '../src/db/migrations');
    const files = fs.readdirSync(dir).filter(n => n.endsWith('.sql')).sort();
    for (const file of files.slice(0, 8)) await db.query(fs.readFileSync(path.join(dir, file), 'utf8'));
    const sql9 = fs.readFileSync(path.join(dir, files[8]), 'utf8');
    await db.query(sql9.slice(0, sql9.indexOf('ALTER TABLE notifications')));
    await applyTiDBMigration(db, files[8], sql9);
    await applyTiDBMigration(db, files[8], sql9);
    await db.query(fs.readFileSync(path.join(dir, files[9]), 'utf8'));
    const sql11 = fs.readFileSync(path.join(dir, files[10]), 'utf8');
    await applyTiDBMigration(db, files[10], sql11);
    await applyTiDBMigration(db, files[10], sql11);
    const [fks] = await db.query("SELECT COLUMN_NAME FROM information_schema.KEY_COLUMN_USAGE WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='notifications' AND COLUMN_NAME IN ('group_id','group_post_id') AND REFERENCED_TABLE_NAME IS NOT NULL");
    assert.equal(fks.length, 2);
    await db.query("ALTER TABLE community_groups MODIFY visibility VARCHAR(20) NOT NULL DEFAULT 'public'");
    await assert.rejects(applyTiDBMigration(db, files[8], sql9), /Existing column differs/);
  } finally {
    if (created) await db.query(`DROP DATABASE ${name}`);
    await db.end();
  }
});
