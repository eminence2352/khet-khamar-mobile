const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { liveEnvironment, validateLive } = require('../scripts/live-config');
const { liveProtection } = require('../src/middleware/live_protection');
const valid = () => ({ NODE_ENV: 'production', DB_SSL: 'true', UPLOAD_DRIVER: 'cloudinary',
  DB_NAME: 'khet_khamar_live', DB_HOST: 'fixture.invalid', DB_PORT: '4000', DB_USER: 'fixture',
  DB_PASSWORD: 'fixture-only', JWT_ACCESS_SECRET: 'a'.repeat(40), JWT_REFRESH_SECRET: 'b'.repeat(40),
  CLOUDINARY_CLOUD_NAME: 'fixture', CLOUDINARY_API_KEY: 'fixture', CLOUDINARY_API_SECRET: 'fixture' });
test('live settings reject laptop DB, unsafe TLS/storage and missing secrets', () => {
  assert.doesNotThrow(() => validateLive(valid()));
  for (const change of [{ DB_NAME: 'khet_khamar' }, { DB_HOST: 'localhost' }, { DB_HOST: '192.168.0.128' },
    { DB_SSL: 'false' }, { UPLOAD_DRIVER: 'local' }, { CLOUDINARY_API_SECRET: '' },
    { JWT_ACCESS_SECRET: '123456' }, { JWT_REFRESH_SECRET: 'a'.repeat(40) }]) {
    assert.throws(() => validateLive({ ...valid(), ...change }));
  }
});
test('live file isolates inherited laptop values and refuses a .env file', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'khet-live-'));
  try {
    const file = path.join(dir, '.env.live');
    fs.writeFileSync(file, 'NODE_ENV=production\nDB_HOST=fixture.invalid\n');
    const result = liveEnvironment(file, { DB_PASSWORD: 'do-not-inherit', PORT: '5000', PATH: 'retained' });
    assert.equal(result.DB_PASSWORD, undefined);
    assert.equal(result.PORT, undefined);
    assert.equal(result.PATH, 'retained');
    assert.equal(result.DB_HOST, 'fixture.invalid');
    fs.writeFileSync(path.join(dir, '.env'), '');
    assert.throws(() => liveEnvironment(path.join(dir, '.env')));
    assert.notEqual(liveEnvironment(null, {}).ENV_FILE, path.resolve(__dirname, '../.env'));
  } finally { fs.rmSync(dir, { recursive: true }); }
});
test('live login guard limits per IP, handles case variations, expires, and excludes polling', () => {
  let time = 0;
  const guard = liveProtection({ now: () => time, max: 2, windowMs: 1000 });
  function call(ip, route = '/api/auth/login', method = 'POST') {
    const output = { headers: {}, statusCode: 200, next: false };
    const res = { setHeader: (k, v) => output.headers[k] = v,
      status: code => { output.statusCode = code; return res; }, json: body => output.body = body };
    guard({ ip, path: route, method }, res, () => output.next = true);
    return output;
  }
  assert.equal(call('A').next, true);
  assert.equal(call('A', '/API/AUTH/LOGIN').next, true);
  const blocked = call('A');
  assert.equal(blocked.statusCode, 429);
  assert.equal(blocked.headers['Retry-After'], '1');
  assert.equal(call('B').next, true);
  assert.equal(call('A', '/api/messages/unread', 'GET').next, true);
  time = 1001;
  assert.equal(call('A').next, true);
});
