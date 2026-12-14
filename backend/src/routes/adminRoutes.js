const router = require('express').Router();
const pool = require('../db/pool');
const { requireAuth, requireRole } = require('../middleware/auth');
const { HttpError, text, id, choice, page } = require('../utils/validation');
const { notify } = require('../services/notifications');
router.use(requireAuth, requireRole('admin'));
router.get('/users', async (req, res) => {
  const current = page(req.query.page);
  const q = req.query.q ? text(req.query.q, 'Search', 100) : '';
  const [rows] = await pool.query('SELECT id,name,email,role,is_banned,created_at FROM users WHERE name LIKE ? OR email LIKE ? ORDER BY id DESC LIMIT 21 OFFSET ?', [`%${q}%`,`%${q}%`,(current-1)*20]);
  res.json({ items: rows.slice(0,20),hasMore: rows.length>20 });
});
router.put('/users/:id/ban', async (req, res) => {
  const userId = id(req.params.id);
  if (typeof req.body.banned !== 'boolean') throw new HttpError(400,'banned must be true or false');
  const [[user]] = await pool.query('SELECT role FROM users WHERE id=?',[userId]);
  if (!user) throw new HttpError(404,'User not found');
  if (user.role === 'admin') throw new HttpError(403,'Administrator accounts cannot be banned here');
  await pool.query('UPDATE users SET is_banned=? WHERE id=?',[req.body.banned,userId]);
  res.json({ banned: req.body.banned });
});
router.get('/requests', async (req,res) => {
  const current = page(req.query.page);
  const [rows] = await pool.query('SELECT r.*,u.name,u.email FROM role_change_requests r JOIN users u ON u.id=r.user_id ORDER BY r.updated_at DESC,r.id DESC LIMIT 21 OFFSET ?',[(current-1)*20]);
  res.json({items:rows.slice(0,20),hasMore:rows.length>20});
});
router.put('/requests/:id', async (req,res) => {
  const status = choice(req.body.status,['approved','rejected'],'status');
  const db = await pool.getConnection();
  try {
    await db.beginTransaction();
    const [[row]] = await db.query('SELECT r.*,u.role,u.is_banned FROM role_change_requests r JOIN users u ON u.id=r.user_id WHERE r.id=? FOR UPDATE',[id(req.params.id)]);
    if (!row) throw new HttpError(404,'Request not found');
    if (row.status !== 'pending') throw new HttpError(409,'This request has already been reviewed');
    if (status === 'approved' && (row.role !== 'basic' || row.is_banned)) throw new HttpError(409,'Only active basic accounts can receive a role');
    if (status === 'approved') await db.query('UPDATE users SET role=? WHERE id=?',[row.requested_role,row.user_id]);
    await db.query('UPDATE role_change_requests SET status=? WHERE id=?',[status,row.id]);
    await notify(row.user_id,req.user.id,'role_request',`Your ${row.requested_role} request was ${status}`,null,db);
    await db.commit(); res.json({status});
  } catch (e) { await db.rollback(); throw e; } finally { db.release(); }
});
router.get('/reports', async (req,res) => {
  const current = page(req.query.page);
  const [rows] = await pool.query('SELECT r.*,u.name AS reported_name,a.name AS reporter_name FROM reports r JOIN users u ON u.id=r.reported_user_id JOIN users a ON a.id=r.reporter_id ORDER BY r.created_at DESC,r.id DESC LIMIT 21 OFFSET ?',[(current-1)*20]);
  res.json({items:rows.slice(0,20),hasMore:rows.length>20});
});
router.put('/reports/:id', async (req,res) => {
  const status=choice(req.body.status,['resolved','dismissed'],'status');
  const [result]=await pool.query('UPDATE reports SET status=? WHERE id=?',[status,id(req.params.id)]);
  if (!result.affectedRows) throw new HttpError(404,'Report not found');
  res.json({status});
});
const contentTables = { posts:'content',comments:'content',listings:'title',news:'title',community_groups:'name',group_posts:'content' };
router.get('/content/:kind', async (req,res) => {
  const kind=choice(req.params.kind,Object.keys(contentTables),'content type');
  const current=page(req.query.page);
  const [rows]=await pool.query(`SELECT id,${contentTables[kind]} AS text,created_at FROM ${kind} ORDER BY id DESC LIMIT 21 OFFSET ?`,[(current-1)*20]);
  res.json({items:rows.slice(0,20),hasMore:rows.length>20});
});
router.delete('/content/:kind/:id', async (req,res) => {
  const kind=choice(req.params.kind,Object.keys(contentTables),'content type');
  const [result]=await pool.query(`DELETE FROM ${kind} WHERE id=?`,[id(req.params.id)]);
  if (!result.affectedRows) throw new HttpError(404,'Content not found');
  res.sendStatus(204);
});
router.post('/news', async (req,res) => {
  const source=text(req.body.source_url,'Source URL',500);
  let url; try { url=new URL(source); } catch (_) { throw new HttpError(400,'Invalid source URL'); }
  if (!['http:','https:'].includes(url.protocol)) throw new HttpError(400,'Use an HTTP or HTTPS source URL');
  const kind=choice(req.body.kind,['news','resource'],'kind');
  const published=req.body.published_at ? new Date(req.body.published_at) : null;
  if ((published && !Number.isFinite(published.getTime())) || (kind==='news' && !published)) throw new HttpError(400,'News requires a valid publication date');
  const [result]=await pool.query('INSERT INTO news (title,summary,source_name,source_url,kind,published_at) VALUES (?,?,?,?,?,?)',[
    text(req.body.title,'Title',200),text(req.body.summary,'Summary',5000),text(req.body.source_name,'Source',100),source,kind,published,
  ]);
  res.status(201).json({id:result.insertId});
});
module.exports=router;
