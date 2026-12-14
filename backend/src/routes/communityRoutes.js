const router = require('express').Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const { HttpError, text, id, page, choice } = require('../utils/validation');
const { notify } = require('../services/notifications');
router.use(requireAuth);
async function otherUser(value, self) {
  const userId = id(value, 'user');
  if (userId === self) throw new HttpError(400, 'Choose another user');
  const [[user]] = await pool.query('SELECT id FROM users WHERE id=? AND is_banned=0', [userId]);
  if (!user) throw new HttpError(404, 'User not found');
  return userId;
}
router.get('/people', async (req, res) => {
  const current = page(req.query.page);
  const search = req.query.q ? text(req.query.q, 'Search', 100) : '';
  const [rows] = await pool.query(`SELECT u.id,u.name,u.district,u.role,u.avatar_url,
    c.id AS connection_id,c.status AS connection_status,c.requester_id,
    EXISTS(SELECT 1 FROM follows f WHERE f.follower_id=? AND f.followed_id=u.id) AS following
    FROM users u LEFT JOIN connections c ON c.low_id=LEAST(u.id,?) AND c.high_id=GREATEST(u.id,?)
    WHERE u.id<>? AND u.is_banned=0 AND u.name LIKE ? ORDER BY u.name,u.id LIMIT 21 OFFSET ?`,
  [req.user.id, req.user.id, req.user.id, req.user.id, `%${search}%`, (current - 1) * 20]);
  res.json({ people: rows.slice(0, 20), hasMore: rows.length > 20 });
});
router.get('/connections', async (req, res) => {
  const current = page(req.query.page);
  const status = req.query.status == null ? null : choice(req.query.status, ['accepted','pending'], 'status');
  const [rows] = await pool.query(`SELECT c.*,u.id AS person_id,u.name,u.role,u.district,u.avatar_url FROM connections c
    JOIN users u ON u.id=IF(c.requester_id=?,c.recipient_id,c.requester_id)
    WHERE (c.requester_id=? OR c.recipient_id=?) AND u.is_banned=0 AND (? IS NULL OR c.status=?)
    ORDER BY c.status DESC,c.created_at DESC,c.id DESC LIMIT 21 OFFSET ?`, [req.user.id, req.user.id, req.user.id, status, status, (current - 1) * 20]);
  res.json({ connections: rows.slice(0, 20), hasMore: rows.length > 20 });
});
router.post('/connections', async (req, res) => {
  const other = await otherUser(req.body.user_id, req.user.id);
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const [result] = await connection.query('INSERT INTO connections (requester_id,recipient_id,low_id,high_id) VALUES (?,?,?,?)', [req.user.id, other, Math.min(req.user.id, other), Math.max(req.user.id, other)]);
    await notify(other, req.user.id, 'connection_request', 'You received a connection request', null, connection);
    await connection.commit(); res.status(201).json({ id: result.insertId });
  } catch (e) { await connection.rollback(); throw e; } finally { connection.release(); }
});
router.put('/connections/:id', async (req, res) => {
  choice(req.body.action, ['accept'], 'action');
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const [[row]] = await connection.query('SELECT * FROM connections WHERE id=? FOR UPDATE', [id(req.params.id)]);
    if (!row) throw new HttpError(404, 'Request not found');
    if (row.recipient_id !== req.user.id) throw new HttpError(403, 'Only the recipient can accept');
    if (row.status === 'pending') {
      await connection.query("UPDATE connections SET status='accepted' WHERE id=?", [row.id]);
      await notify(row.requester_id, req.user.id, 'connection_accepted', 'Your connection request was accepted', null, connection);
    }
    await connection.commit(); res.json({ accepted: true });
  } catch (e) { await connection.rollback(); throw e; } finally { connection.release(); }
});
router.delete('/connections/:id', async (req, res) => {
  const [result] = await pool.query('DELETE FROM connections WHERE id=? AND (requester_id=? OR recipient_id=?)', [id(req.params.id), req.user.id, req.user.id]);
  if (!result.affectedRows) throw new HttpError(404, 'Connection not found');
  res.sendStatus(204);
});
router.put('/follows/:id', async (req, res) => {
  const other = await otherUser(req.params.id, req.user.id);
  await pool.query('INSERT IGNORE INTO follows (follower_id,followed_id) VALUES (?,?)', [req.user.id, other]);
  res.json({ following: true });
});
router.delete('/follows/:id', async (req, res) => {
  await pool.query('DELETE FROM follows WHERE follower_id=? AND followed_id=?', [req.user.id, id(req.params.id)]);
  res.sendStatus(204);
});
router.get('/notifications', async (req, res) => {
  const current = page(req.query.page);
  const [rows] = await pool.query('SELECT n.*,u.name AS actor_name,u.avatar_url AS actor_avatar_url FROM notifications n LEFT JOIN users u ON u.id=n.actor_id WHERE n.user_id=? ORDER BY n.created_at DESC,n.id DESC LIMIT 21 OFFSET ?', [req.user.id, (current - 1) * 20]);
  const [[count]] = await pool.query('SELECT COUNT(*) AS unread FROM notifications WHERE user_id=? AND is_read=0', [req.user.id]);
  res.json({ notifications: rows.slice(0, 20), hasMore: rows.length > 20, ...count });
});
router.put('/notifications/read', async (req, res) => {
  if (req.body.is_read != null && typeof req.body.is_read !== 'boolean') throw new HttpError(400,'is_read must be a boolean');
  const read = req.body.is_read !== false;
  if (req.body.id != null) await pool.query('UPDATE notifications SET is_read=? WHERE id=? AND user_id=?', [read, id(req.body.id), req.user.id]);
  else {
    if (!read) throw new HttpError(400,'Choose a notification to mark unread');
    await pool.query('UPDATE notifications SET is_read=1 WHERE user_id=?', [req.user.id]);
  }
  res.json({ read });
});
router.delete('/notifications/:id', async (req,res) => {
  const [result] = await pool.query('DELETE FROM notifications WHERE id=? AND user_id=?',[id(req.params.id),req.user.id]);
  if (!result.affectedRows) throw new HttpError(404,'Notification not found');
  res.sendStatus(204);
});
router.post('/reports', async (req, res) => {
  const other = await otherUser(req.body.user_id, req.user.id);
  await pool.query('INSERT INTO reports (reporter_id,reported_user_id,reason) VALUES (?,?,?)', [req.user.id, other, text(req.body.reason, 'Reason', 1000)]);
  res.status(201).json({ submitted: true });
});
module.exports = router;
