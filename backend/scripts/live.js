const path = require('node:path');
const fs = require('node:fs');
const crypto = require('node:crypto');
const { spawn } = require('node:child_process');
const { liveEnvironment, validateLive } = require('./live-config');

async function main() {
  const [action, ...args] = process.argv.slice(2);
  const fileIndex = args.indexOf('--env-file');
  const file = fileIndex < 0 ? null : args.splice(fileIndex, 2)[1];
  if (fileIndex >= 0 && !file) throw new Error('--env-file requires a path');
  if (!['check', 'connect', 'migrate', 'start', 'admin'].includes(action) ||
      (action === 'admin' ? args.length !== 1 || !args[0].includes('@') : args.length !== 0)) {
    throw new Error('Usage: node scripts/live.js check|connect|migrate|start|admin [email] [--env-file .env.live]');
  }
  const env = liveEnvironment(file);
  validateLive(env);
  console.log('Live configuration valid (values hidden); laptop configuration not loaded.');
  if (action === 'check') return;
  if (action === 'connect') {
    const db = await require('mysql2/promise').createConnection({
      ...require('../src/db/config').databaseConfig(env), connectTimeout: 10000,
    });
    try {
      await db.query('SELECT 1');
      const lockName = `khet_preflight_${crypto.randomBytes(8).toString('hex')}`;
      const [[lock]] = await db.query('SELECT GET_LOCK(?, 1) AS acquired', [lockName]);
      if (!lock.acquired) throw new Error('Database advisory lock check failed');
      await db.query('SELECT RELEASE_LOCK(?)', [lockName]);
      const [tables] = await db.query("SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='schema_migrations'");
      if (!tables.length) console.log('Database reachable with TLS; fresh schema awaiting migrations.');
      else {
        const [rows] = await db.query('SELECT name,checksum FROM schema_migrations');
        const known = new Map(rows.map(r => [r.name, r.checksum]));
        const dir = path.join(__dirname, '../src/db/migrations');
        const files = fs.readdirSync(dir).filter(n => n.endsWith('.sql'));
        for (const name of files) {
          const hash = crypto.createHash('sha256').update(fs.readFileSync(path.join(dir, name), 'utf8').replace(/\r\n/g, '\n')).digest('hex');
          if (known.get(name) !== hash) throw new Error('Schema is missing or differs from checked-in migrations; run the live migration step');
        }
        console.log(`Database reachable with TLS; ${files.length} migration checksums match.`);
      }
    } finally { await db.end(); }
    await require('cloudinary').v2.api.ping({ cloud_name: env.CLOUDINARY_CLOUD_NAME,
      api_key: env.CLOUDINARY_API_KEY, api_secret: env.CLOUDINARY_API_SECRET, timeout: 10000 });
    console.log('Cloudinary credentials accepted. No users, photos or content written.');
    return;
  }
  const script = { migrate: 'scripts/migrate.js', start: 'src/live_server.js', admin: 'scripts/make-admin.js' }[action];
  const child = spawn(process.execPath, [script, ...args], { cwd: path.join(__dirname, '..'), env, stdio: 'inherit' });
  child.on('error', () => { console.error('Could not start live command'); process.exitCode = 1; });
  child.on('exit', code => { process.exitCode = code ?? 1; });
  for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => child.kill(signal));
}
main().catch(error => {
  // Provider errors can contain connection details; print no raw objects/messages.
  console.error(error.code ? 'Live provider check failed; check dashboard credentials/network access.' :
    error.http_code ? 'Cloudinary check failed; check credentials in its dashboard.' : error.message);
  process.exitCode = 1;
});
