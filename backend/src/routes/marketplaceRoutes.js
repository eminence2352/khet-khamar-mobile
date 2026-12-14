const router = require('express').Router();
const pool = require('../db/pool');
const { requireAuth, requireRole } = require('../middleware/auth');
const { HttpError, text, id, choice, page, imagePath } = require('../utils/validation');
const categories = ['crops', 'livestock', 'equipment', 'supplies', 'other'];
router.use(requireAuth);
const select = `SELECT l.*, u.name AS seller_name, u.avatar_url AS seller_avatar_url,
  (SELECT AVG(rating) FROM seller_reviews WHERE seller_id = l.seller_id) AS seller_rating,
  (SELECT COUNT(*) FROM seller_reviews WHERE seller_id = l.seller_id) AS review_count
  FROM listings l JOIN users u ON u.id = l.seller_id`;

function fields(body) {
  const price = Number(body.price);
  if (body.price === '' || body.price == null || !Number.isFinite(price) || price < 0 || price > 9999999999.99) throw new HttpError(400, 'Price must be a nonnegative amount');
  return [text(body.title, 'Title', 120), text(body.description, 'Description', 5000),
    choice(body.category, categories, 'category'), price.toFixed(2), text(body.unit, 'Unit', 30),
    text(body.district, 'District', 100), text(body.thana, 'Thana', 100), imagePath(body.image_url),
    choice(body.status || 'active', ['active', 'sold'], 'status')];
}
async function owned(listingId, userId) {
  const [[row]] = await pool.query('SELECT seller_id FROM listings WHERE id = ?', [listingId]);
  if (!row) throw new HttpError(404, 'Listing not found');
  if (row.seller_id !== userId) throw new HttpError(403, 'Only the seller can change this listing');
}
router.get('/', async (req, res) => {
  const currentPage = page(req.query.page);
  const conditions = ['u.is_banned = 0'];
  const params = [];
  if (req.query.mine === 'true') { conditions.push('l.seller_id = ?'); params.push(req.user.id); }
  else conditions.push("l.status = 'active'");
  if (req.query.sellerId) { conditions.push('l.seller_id = ?'); params.push(id(req.query.sellerId, 'seller')); }
  if (req.query.q) { conditions.push('(l.title LIKE ? OR l.description LIKE ?)'); const q = text(req.query.q, 'Search', 100); params.push(`%${q}%`, `%${q}%`); }
  if (req.query.district) { conditions.push('l.district = ?'); params.push(text(req.query.district, 'District', 100)); }
  if (req.query.category) { conditions.push('l.category = ?'); params.push(choice(req.query.category, categories, 'category')); }
  const [rows] = await pool.query(`${select} WHERE ${conditions.join(' AND ')} ORDER BY l.created_at DESC, l.id DESC LIMIT 21 OFFSET ?`, [...params, (currentPage - 1) * 20]);
  res.json({ listings: rows.slice(0, 20), page: currentPage, hasMore: rows.length > 20 });
});
router.post('/', requireRole('seller', 'admin'), async (req, res) => {
  const values = fields(req.body);
  const [result] = await pool.query('INSERT INTO listings (seller_id,title,description,category,price,unit,district,thana,image_url,status) VALUES (?,?,?,?,?,?,?,?,?,?)', [req.user.id, ...values]);
  res.status(201).json({ id: result.insertId });
});
router.get('/:id', async (req, res) => {
  const [[row]] = await pool.query(`${select} WHERE l.id = ? AND u.is_banned = 0`, [id(req.params.id)]);
  if (!row) throw new HttpError(404, 'Listing not found');
  const [[seller]] = await pool.query('SELECT phone FROM users WHERE id = ?', [row.seller_id]);
  res.json({ ...row, seller_phone: seller.phone });
});
router.put('/:id', requireRole('seller', 'admin'), async (req, res) => {
  const listingId = id(req.params.id);
  const values = fields(req.body);
  await owned(listingId, req.user.id);
  await pool.query('UPDATE listings SET title=?,description=?,category=?,price=?,unit=?,district=?,thana=?,image_url=?,status=? WHERE id=?', [...values, listingId]);
  res.json({ id: listingId });
});
router.delete('/:id', async (req, res) => {
  const listingId = id(req.params.id);
  await owned(listingId, req.user.id);
  await pool.query('DELETE FROM listings WHERE id=?', [listingId]);
  res.sendStatus(204);
});
module.exports = router;
