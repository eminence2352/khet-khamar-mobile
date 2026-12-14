// backend/src/db/pool.js
const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  ...require('./config').databaseConfig(),
  waitForConnections: true,
  connectionLimit: 5,
  queueLimit: 0,
});

module.exports = pool;
