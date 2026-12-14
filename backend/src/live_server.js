// Render-only entry point. The LAN server continues using server.js unchanged.
const { validateLive } = require('../scripts/live-config');
validateLive(process.env);
const express = require('express');
const { liveProtection } = require('./middleware/live_protection');
const wrapper = express();
wrapper.disable('x-powered-by');
wrapper.set('trust proxy', 1); // Render terminates HTTPS at its reverse proxy.
wrapper.use(liveProtection());
const app = require('./app');
const pool = require('./db/pool');
wrapper.get('/api/ready', async (req, res) => {
  let timer;
  try {
    await Promise.race([
      pool.query({ sql: 'SELECT 1', timeout: 3000 }),
      new Promise((_, reject) => { timer = setTimeout(() => reject(new Error('timeout')), 3500); }),
    ]);
    res.json({ status: 'ok' });
  } catch (_) { res.status(503).json({ status: 'unavailable' }); }
  finally { clearTimeout(timer); }
});
wrapper.use(app);
const server = wrapper.listen(Number(process.env.PORT || 10000), '0.0.0.0', () => console.log('Live API started'));
function shutdown() {
  server.close(() => pool.end().finally(() => process.exit(0)));
  setTimeout(() => process.exit(1), 10000).unref();
}
process.once('SIGTERM', shutdown);
process.once('SIGINT', shutdown);
