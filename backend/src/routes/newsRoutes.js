const router = require('express').Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const { page } = require('../utils/validation');
router.get('/', requireAuth, async (req, res) => {
  const current = page(req.query.page);
  const [rows] = await pool.query('SELECT * FROM news ORDER BY COALESCE(published_at,created_at) DESC, id DESC LIMIT 21 OFFSET ?', [(current - 1) * 20]);
  res.json({ articles: rows.slice(0, 20), hasMore: rows.length > 20 });
});
module.exports = router;
