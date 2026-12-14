const express = require('express');
const router = express.Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const upload = require('../middleware/upload');
const fs = require('node:fs/promises');
const { HttpError } = require('../utils/validation');
const { storeImage } = require('../services/image_storage');

const profileColumns = 'id, name, email, phone, district, avatar_url, role, created_at';

// GET /api/users/me — current user's own profile
router.get('/me', requireAuth, async (req, res) => {
  try {
    const [[user]] = await pool.query(
      `SELECT ${profileColumns} FROM users WHERE id = ?`,
      [req.user.id]
    );

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    res.json(user);
  } catch (err) {
    console.error('get me failed:', err);
    res.status(500).json({ error: 'Failed to fetch profile' });
  }
});

router.put('/me', requireAuth, async (req, res) => {
  if (Object.hasOwn(req.body, 'avatar_url')) throw new HttpError(400, 'Use the profile photo upload to change your photo');
  const { text } = require('../utils/validation');
  const name = text(req.body.name, 'Name', 100);
  const district = text(req.body.district, 'District', 100, true);
  await pool.query('UPDATE users SET name=?,district=? WHERE id=?', [name,district,req.user.id]);
  res.json({ updated: true });
});

// The file belongs to this authenticated user; no client-supplied URL/user ID is accepted.
router.post('/me/avatar', requireAuth, (req, res, next) => {
  upload.single('image')(req, res, async error => {
    if (error) return next(new HttpError(400, error.code === 'LIMIT_FILE_SIZE' ? 'Photo must be 5 MB or smaller' : error.message));
    if (!req.file) return next(new HttpError(400, 'Choose a JPEG, PNG or WebP photo'));
    try {
      const file = await fs.open(req.file.path, 'r');
      const header = Buffer.alloc(12);
      try { await file.read(header, 0, header.length, 0); } finally { await file.close(); }
      const jpeg = header[0] === 0xff && header[1] === 0xd8 && header[2] === 0xff;
      const png = header.subarray(0, 8).equals(Buffer.from([0x89,0x50,0x4e,0x47,0x0d,0x0a,0x1a,0x0a]));
      const webp = header.toString('ascii',0,4) === 'RIFF' && header.toString('ascii',8,12) === 'WEBP';
      const matches = { 'image/jpeg': jpeg, 'image/png': png, 'image/webp': webp };
      if (!matches[req.file.mimetype]) throw new HttpError(400, 'This file is not a supported photo');
      const avatar = await storeImage(req.file);
      await pool.query('UPDATE users SET avatar_url=? WHERE id=?', [avatar, req.user.id]);
      // Replacements/removal detach references only: an older file might be shared in a post.
      res.status(201).json({ avatar_url: avatar });
    } catch (error) {
      // This request's newly created, unreferenced file is the only safe cleanup target.
      await fs.unlink(req.file.path).catch(() => {});
      next(error);
    }
  });
});

router.delete('/me/avatar', requireAuth, async (req, res) => {
  await pool.query('UPDATE users SET avatar_url=NULL WHERE id=?', [req.user.id]);
  res.json({ avatar_url: null });
});
router.get('/me/role-request', requireAuth, async (req, res) => {
  const [[request]] = await pool.query('SELECT requested_role,status,updated_at FROM role_change_requests WHERE user_id=?', [req.user.id]);
  res.json({ request: request || null });
});
router.post('/me/role-request', requireAuth, async (req, res) => {
  const { HttpError, choice } = require('../utils/validation');
  const role = choice(req.body.role, ['seller','expert'], 'role');
  if (req.user.role !== 'basic') throw new HttpError(409, 'You already have a role');
  await pool.query("INSERT INTO role_change_requests (user_id,requested_role) VALUES (?,?) ON DUPLICATE KEY UPDATE requested_role=VALUES(requested_role),status='pending'", [req.user.id,role]);
  res.status(201).json({ status: 'pending' });
});
// Public profile deliberately excludes account email and phone.
router.get('/:id', requireAuth, async (req, res) => {
  const userId = require('../utils/validation').id(req.params.id);
  const [[user]] = await pool.query(`SELECT id,name,district,avatar_url,role,created_at,
    (SELECT COUNT(*) FROM posts WHERE user_id=u.id) AS post_count,
    (SELECT COUNT(*) FROM listings WHERE seller_id=u.id AND status='active') AS listing_count
    FROM users u WHERE id=? AND is_banned=0`, [userId]);
  if (!user) throw new HttpError(404, 'Profile unavailable');
  const [[connection]] = await pool.query('SELECT id,status,requester_id FROM connections WHERE low_id=? AND high_id=?',
    [Math.min(userId, req.user.id), Math.max(userId, req.user.id)]);
  res.json({ ...user, connection: connection || null });
});
module.exports = router;
