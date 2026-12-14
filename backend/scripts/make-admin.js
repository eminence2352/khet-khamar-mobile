require('dotenv').config({ path: process.env.ENV_FILE || require('node:path').join(__dirname, '../.env') });
const pool=require('../src/db/pool');
(async () => {
  try {
    const email=process.argv[2];
    if (!email || !email.includes('@')) throw new Error('Usage: npm run admin:grant -- your-account-email');
    const [result]=await pool.query("UPDATE users SET role='admin' WHERE email=? AND is_banned=0",[email]);
    if (!result.affectedRows) throw new Error('Active account not found');
    console.log('Administrator access granted. Sign in at /admin.');
  } catch (e) { console.error(e.code || e.message); process.exitCode=1; }
  finally { await pool.end(); }
})();
