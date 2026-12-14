const jwt = require('jsonwebtoken');
const pool = require('../db/pool');

async function requireAuth(req, res, next) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) return res.status(401).json({ error: 'No token provided' });
  let decoded;
  try { decoded = jwt.verify(header.slice(7), process.env.JWT_ACCESS_SECRET); }
  catch (_) { return res.status(401).json({ error: 'Invalid or expired token' }); }
  try {
    const [[user]] = await pool.query('SELECT id, role, is_banned FROM users WHERE id=?', [decoded.id]);
    if (!user) return res.status(401).json({ error: 'User no longer exists' });
    if (user.is_banned) return res.status(403).json({ error: 'This account has been banned' });
    req.user = { id: user.id, role: user.role };
    next();
  } catch (error) { next(error); }
}
function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: 'Not authenticated' });
    if (!roles.includes(req.user.role)) return res.status(403).json({ error: 'Insufficient permissions' });
    next();
  };
}
module.exports = { requireAuth, requireRole };
