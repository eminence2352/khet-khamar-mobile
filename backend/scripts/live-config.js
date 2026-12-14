const fs = require('node:fs');
const path = require('node:path');
const { parse } = require('dotenv');

// File mode is deliberately isolated from inherited laptop DB/JWT settings.
function liveEnvironment(file, inherited = process.env) {
  const env = { ...inherited };
  if (file) {
    const resolved = fs.realpathSync(file);
    const laptop = path.resolve(__dirname, '../.env');
    if (resolved.toLowerCase() === laptop.toLowerCase() || path.basename(resolved) === '.env') {
      throw new Error('Use a separate .env.live file, never the laptop .env');
    }
    for (const key of Object.keys(env)) {
      if (/^(DB_|JWT_|CLOUDINARY_|UPLOAD_|CORS_|NODE_ENV$|PORT$|ENV_FILE$)/.test(key)) delete env[key];
    }
    Object.assign(env, parse(fs.readFileSync(resolved)));
    env.ENV_FILE = resolved;
  } else {
    // Do not let app.js or migrate.js fall back to the laptop .env.
    env.ENV_FILE = path.join(__dirname, '.no-live-env-fallback');
  }
  return env;
}

function validateLive(env) {
  const errors = [];
  const required = ['DB_HOST', 'DB_PORT', 'DB_USER', 'DB_PASSWORD', 'DB_NAME',
    'JWT_ACCESS_SECRET', 'JWT_REFRESH_SECRET', 'CLOUDINARY_CLOUD_NAME',
    'CLOUDINARY_API_KEY', 'CLOUDINARY_API_SECRET'];
  for (const key of required) {
    if (!env[key] || /^(your-|replace-|example)/i.test(env[key])) errors.push(`${key} must be configured`);
  }
  if (env.NODE_ENV !== 'production') errors.push('NODE_ENV must be production');
  if (env.DB_SSL !== 'true') errors.push('DB_SSL must be true');
  if (env.UPLOAD_DRIVER !== 'cloudinary') errors.push('UPLOAD_DRIVER must be cloudinary');
  if (env.DB_NAME !== 'khet_khamar_live') errors.push('DB_NAME must be the separate khet_khamar_live database');
  if (/^(localhost|127\.|0\.|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|::1$)/i.test(env.DB_HOST || '')) {
    errors.push('Live tools refuse a laptop/private database host');
  }
  if (!Number.isInteger(Number(env.DB_PORT)) || Number(env.DB_PORT) < 1 || Number(env.DB_PORT) > 65535) errors.push('DB_PORT is invalid');
  for (const key of ['JWT_ACCESS_SECRET', 'JWT_REFRESH_SECRET']) {
    if ((env[key] || '').length < 32) errors.push(`${key} must have at least 32 characters`);
  }
  if (env.JWT_ACCESS_SECRET === env.JWT_REFRESH_SECRET) errors.push('JWT secrets must be different');
  if (errors.length) throw new Error(errors.join('\n'));
}
module.exports = { liveEnvironment, validateLive };
