const router = require('express').Router({ mergeParams: true });
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const { HttpError, text, id, page } = require('../utils/validation');
router.use(requireAuth);
router.get('/', async (req, res) => {
  const seller = id(req.params.sellerId);
  const currentPage = page(req.query.page);
  const [rows] = await pool.query('SELECT r.*, u.name AS reviewer_name, u.avatar_url AS reviewer_avatar_url FROM seller_reviews r JOIN users u ON u.id=r.reviewer_id WHERE r.seller_id=? ORDER BY r.updated_at DESC, r.id DESC LIMIT 21 OFFSET ?', [seller, (currentPage - 1) * 20]);
  const [[summary]] = await pool.query('SELECT AVG(rating) AS average, COUNT(*) AS count FROM seller_reviews WHERE seller_id=?', [seller]);
  const [[mine]] = await pool.query('SELECT rating,content FROM seller_reviews WHERE seller_id=? AND reviewer_id=?', [seller, req.user.id]);
  res.json({ reviews: rows.slice(0, 20), hasMore: rows.length > 20, ...summary, mine: mine || null });
});
router.put('/me', async (req, res) => {
  const seller = id(req.params.sellerId);
  if (seller === req.user.id) throw new HttpError(400, 'You cannot review yourself');
  const [[user]] = await pool.query("SELECT id FROM users WHERE id=? AND role IN ('seller','admin') AND is_banned=0", [seller]);
  if (!user) throw new HttpError(404, 'Seller not found');
  const rating = Number(req.body.rating);
  if (!Number.isInteger(rating) || rating < 1 || rating > 5) throw new HttpError(400, 'Rating must be 1-5');
  const content = text(req.body.content, 'Review', 1000);
  await pool.query('INSERT INTO seller_reviews (seller_id,reviewer_id,rating,content) VALUES (?,?,?,?) ON DUPLICATE KEY UPDATE rating=VALUES(rating),content=VALUES(content)', [seller, req.user.id, rating, content]);
  res.json({ saved: true });
});
router.delete('/me', async (req, res) => {
  await pool.query('DELETE FROM seller_reviews WHERE seller_id=? AND reviewer_id=?', [id(req.params.sellerId), req.user.id]);
  res.sendStatus(204);
});
module.exports = router;
