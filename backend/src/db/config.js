const fs = require('node:fs');

function databaseConfig(env = process.env) {
  const sslEnabled = env.DB_SSL === 'true';
  if (env.NODE_ENV === 'production' && !sslEnabled) throw new Error('Live database connections require DB_SSL=true');
  return {
    host: env.DB_HOST || 'localhost', port: Number(env.DB_PORT || 3306),
    user: env.DB_USER || 'root', password: env.DB_PASSWORD || '',
    database: env.DB_NAME || 'khet_khamar',
    ...(sslEnabled ? { ssl: { rejectUnauthorized: true, minVersion: 'TLSv1.2',
      ...(env.DB_SSL_CA_PATH ? { ca: fs.readFileSync(env.DB_SSL_CA_PATH, 'utf8') } : {}),
    }} : {}),
  };
}
module.exports = { databaseConfig };
