const router = require('express').Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const { HttpError, text, id, page, choice, imagePath } = require('../utils/validation');
router.use(requireAuth);

async function group(value, db = pool, lock = false) {
  const [[row]] = await db.query(`SELECT g.*,u.name AS owner_name,u.avatar_url AS owner_avatar_url FROM community_groups g
    JOIN users u ON u.id=g.owner_id WHERE g.id=? AND u.is_banned=0${lock ? ' FOR UPDATE' : ''}`, [id(value)]);
  if (!row) throw new HttpError(404, 'Group not found');
  return row;
}
async function member(groupId, userId, db = pool) {
  const [[row]] = await db.query('SELECT user_id FROM group_members WHERE group_id=? AND user_id=?', [groupId,userId]);
  return !!row;
}
async function requireMember(row, userId, db = pool) {
  if (!await member(row.id,userId,db)) throw new HttpError(403,'Join this group before interacting with posts');
}
async function requireRead(row, userId, db = pool) {
  if (row.visibility === 'private' && !await member(row.id,userId,db)) throw new HttpError(403,'Only approved members can view this private group');
}
function requireOwner(row, userId) {
  if (row.owner_id !== userId) throw new HttpError(403,'Only the group owner can do this');
}
async function transaction(value, action) {
  const db = await pool.getConnection();
  try {
    await db.beginTransaction();
    const row = await group(value,db,true);
    const result = await action(row,db);
    await db.commit(); return result;
  } catch(e) { await db.rollback(); throw e; } finally { db.release(); }
}
async function notifyGroup(db, recipient, actor, kind, message, groupId, postId = null) {
  if (recipient === actor) return;
  await db.query('INSERT INTO notifications (user_id,actor_id,kind,message,group_id,group_post_id) VALUES (?,?,?,?,?,?)',
    [recipient,actor,kind,message,groupId,postId]);
}
async function post(groupId, postId, db = pool) {
  const [[row]] = await db.query('SELECT p.*,u.name AS author_name,u.avatar_url AS author_avatar_url FROM group_posts p JOIN users u ON u.id=p.user_id WHERE p.id=? AND p.group_id=? AND u.is_banned=0',[id(postId),groupId]);
  if (!row) throw new HttpError(404,'Post not found'); return row;
}
router.get('/', async(req,res) => {
  const current=page(req.query.page),q=req.query.q?text(req.query.q,'Search',100):'';
  const [rows]=await pool.query(`SELECT g.*,u.name AS owner_name,u.avatar_url AS owner_avatar_url,
    (SELECT COUNT(*) FROM group_members m WHERE m.group_id=g.id) AS member_count,
    EXISTS(SELECT 1 FROM group_members m WHERE m.group_id=g.id AND m.user_id=?) AS joined,
    (SELECT r.status FROM group_join_requests r WHERE r.group_id=g.id AND r.user_id=?) AS request_status
    FROM community_groups g JOIN users u ON u.id=g.owner_id
    WHERE u.is_banned=0 AND g.name LIKE ? ORDER BY g.id DESC LIMIT 21 OFFSET ?`,
    [req.user.id,req.user.id,`%${q}%`,(current-1)*20]);
  res.json({groups:rows.slice(0,20),hasMore:rows.length>20});
});
router.post('/', async(req,res) => {
  const name=text(req.body.name,'Name',120),description=text(req.body.description,'Description',2000);
  const visibility=choice(req.body.visibility ?? 'public',['public','private'],'visibility');
  const db=await pool.getConnection();
  try {
    await db.beginTransaction();
    const [result]=await db.query('INSERT INTO community_groups (owner_id,name,description,visibility) VALUES (?,?,?,?)',[req.user.id,name,description,visibility]);
    await db.query('INSERT INTO group_members (group_id,user_id) VALUES (?,?)',[result.insertId,req.user.id]);
    await db.commit();res.status(201).json({id:result.insertId});
  } catch(e) {await db.rollback();throw e;} finally {db.release();}
});
router.get('/:id', async(req,res) => {
  const row=await group(req.params.id),current=page(req.query.page);
  const joined=await member(row.id,req.user.id), canRead=row.visibility==='public'||joined;
  const [[count]]=await pool.query('SELECT COUNT(*) AS member_count FROM group_members WHERE group_id=?',[row.id]);
  const [[request]]=await pool.query('SELECT status FROM group_join_requests WHERE group_id=? AND user_id=?',[row.id,req.user.id]);
  let pending=0;
  if (row.owner_id===req.user.id) {
    const [[result]]=await pool.query("SELECT COUNT(*) AS n FROM group_join_requests WHERE group_id=? AND status='pending'",[row.id]); pending=result.n;
  }
  let posts=[];
  if(canRead) [posts]=await pool.query(`SELECT p.*,u.name AS author_name,u.avatar_url AS author_avatar_url,
    (SELECT COUNT(*) FROM group_post_likes l WHERE l.post_id=p.id) AS like_count,
    EXISTS(SELECT 1 FROM group_post_likes l WHERE l.post_id=p.id AND l.user_id=?) AS liked_by_me,
    (SELECT COUNT(*) FROM group_post_comments c JOIN users cu ON cu.id=c.user_id WHERE c.post_id=p.id AND cu.is_banned=0) AS comment_count
    FROM group_posts p JOIN users u ON u.id=p.user_id WHERE p.group_id=? AND u.is_banned=0 ORDER BY p.id DESC LIMIT 21 OFFSET ?`,
    [req.user.id,row.id,(current-1)*20]);
  res.json({...row,...count,joined,can_view_posts:canRead,request_status:request?.status||null,
    pending_requests:pending,posts:posts.slice(0,20),hasMore:posts.length>20});
});
router.put('/:id', async(req,res) => {
  await transaction(req.params.id,async(row,db)=>{
    requireOwner(row,req.user.id);
    const visibility=choice(req.body.visibility??row.visibility,['public','private'],'visibility');
    await db.query('UPDATE community_groups SET name=?,description=?,visibility=? WHERE id=?',[
      text(req.body.name,'Name',120),text(req.body.description,'Description',2000),visibility,row.id]);
    // Existing members stay members. Pending private requests are not auto-approved.
  });
  res.json({updated:true});
});
router.put('/:id/membership', async(req,res) => {
  const result=await transaction(req.params.id,async(row,db)=>{
    if(await member(row.id,req.user.id,db)) return {joined:true,request_status:null};
    if(row.visibility==='private') {
      const [[existing]]=await db.query('SELECT status FROM group_join_requests WHERE group_id=? AND user_id=?',[row.id,req.user.id]);
      await db.query("INSERT INTO group_join_requests (group_id,user_id) VALUES (?,?) ON DUPLICATE KEY UPDATE status='pending',created_at=CURRENT_TIMESTAMP",[row.id,req.user.id]);
      if(existing?.status!=='pending') await notifyGroup(db,row.owner_id,req.user.id,'group_join_request','A farmer requested to join your group',row.id);
      return {joined:false,request_status:'pending'};
    }
    await db.query('INSERT INTO group_members (group_id,user_id) VALUES (?,?)',[row.id,req.user.id]);
    await db.query('DELETE FROM group_join_requests WHERE group_id=? AND user_id=?',[row.id,req.user.id]);
    return {joined:true,request_status:null};
  });
  res.json(result);
});
router.delete('/:id/membership', async(req,res) => {
  await transaction(req.params.id,async(row,db)=>{
    if(row.owner_id===req.user.id) throw new HttpError(409,'The owner must delete the group instead of leaving');
    await db.query('DELETE FROM group_members WHERE group_id=? AND user_id=?',[row.id,req.user.id]);
    await db.query('DELETE FROM group_join_requests WHERE group_id=? AND user_id=?',[row.id,req.user.id]);
  });res.sendStatus(204);
});
router.get('/:id/requests', async(req,res) => {
  const row=await group(req.params.id),current=page(req.query.page);requireOwner(row,req.user.id);
  const [rows]=await pool.query(`SELECT u.id,u.name,u.role,u.avatar_url,r.created_at FROM group_join_requests r
    JOIN users u ON u.id=r.user_id WHERE r.group_id=? AND r.status='pending' AND u.is_banned=0
    ORDER BY r.created_at,u.id LIMIT 21 OFFSET ?`,[row.id,(current-1)*20]);
  res.json({requests:rows.slice(0,20),hasMore:rows.length>20});
});
router.put('/:id/requests/:userId', async(req,res) => {
  const action=choice(req.body.action,['accept','reject'],'action'),userId=id(req.params.userId);
  await transaction(req.params.id,async(row,db)=>{
    requireOwner(row,req.user.id);
    const [[request]]=await db.query("SELECT r.user_id FROM group_join_requests r JOIN users u ON u.id=r.user_id WHERE r.group_id=? AND r.user_id=? AND r.status='pending' AND u.is_banned=0",[row.id,userId]);
    if(!request) throw new HttpError(404,'Pending request not found');
    if(action==='accept') {
      await db.query('INSERT IGNORE INTO group_members (group_id,user_id) VALUES (?,?)',[row.id,userId]);
      await db.query('DELETE FROM group_join_requests WHERE group_id=? AND user_id=?',[row.id,userId]);
    } else await db.query("UPDATE group_join_requests SET status='rejected' WHERE group_id=? AND user_id=?",[row.id,userId]);
    await notifyGroup(db,userId,req.user.id,`group_join_${action==='accept'?'accepted':'rejected'}`,
      action==='accept'?'Your group join request was accepted':'Your group join request was not approved',row.id);
  });res.json({accepted:action==='accept'});
});
router.get('/:id/members', async(req,res) => {
  const row=await group(req.params.id),current=page(req.query.page);await requireRead(row,req.user.id);
  const [rows]=await pool.query('SELECT u.id,u.name,u.role,u.avatar_url FROM group_members m JOIN users u ON u.id=m.user_id WHERE m.group_id=? AND u.is_banned=0 ORDER BY m.joined_at,u.id LIMIT 21 OFFSET ?',[row.id,(current-1)*20]);
  res.json({owner_id:row.owner_id,members:rows.slice(0,20),hasMore:rows.length>20});
});
router.delete('/:id/members/:userId', async(req,res) => {
  const userId=id(req.params.userId);
  await transaction(req.params.id,async(row,db)=>{
    requireOwner(row,req.user.id);
    if(userId===row.owner_id) throw new HttpError(400,'Cannot remove the owner');
    await db.query('DELETE FROM group_members WHERE group_id=? AND user_id=?',[row.id,userId]);
  });res.sendStatus(204);
});
router.post('/:id/posts', async(req,res) => {
  const image=imagePath(req.body.image_url);
  const content=text(req.body.content,'Post',5000,!!image) || '';
  const result=await transaction(req.params.id,async(row,db)=>{
    await requireMember(row,req.user.id,db);
    const [result]=await db.query('INSERT INTO group_posts (group_id,user_id,content,image_url) VALUES (?,?,?,?)',[row.id,req.user.id,content,image]);return result;
  });res.status(201).json({id:result.insertId});
});
router.post('/:id/posts/:postId/like', async(req,res) => {
  const result=await transaction(req.params.id,async(row,db)=>{
    await requireMember(row,req.user.id,db);const item=await post(row.id,req.params.postId,db);
    const [[liked]]=await db.query('SELECT user_id FROM group_post_likes WHERE post_id=? AND user_id=?',[item.id,req.user.id]);
    if(liked) await db.query('DELETE FROM group_post_likes WHERE post_id=? AND user_id=?',[item.id,req.user.id]);
    else await db.query('INSERT INTO group_post_likes (post_id,user_id) VALUES (?,?)',[item.id,req.user.id]);
    const [[count]]=await db.query('SELECT COUNT(*) AS like_count FROM group_post_likes WHERE post_id=?',[item.id]);
    return {...count,liked_by_me:!liked};
  });res.json(result);
});
router.get('/:id/posts/:postId/comments', async(req,res) => {
  const row=await group(req.params.id),current=page(req.query.page);await requireRead(row,req.user.id);
  const item=await post(row.id,req.params.postId);
  const [comments]=await pool.query('SELECT c.*,u.name AS author_name,u.avatar_url AS author_avatar_url FROM group_post_comments c JOIN users u ON u.id=c.user_id WHERE c.post_id=? AND u.is_banned=0 ORDER BY c.id DESC LIMIT 21 OFFSET ?',[item.id,(current-1)*20]);
  res.json({post:item,owner_id:row.owner_id,joined:await member(row.id,req.user.id),comments:comments.slice(0,20),hasMore:comments.length>20});
});
router.post('/:id/posts/:postId/comments', async(req,res) => {
  const content=text(req.body.content,'Comment',2000);
  const result=await transaction(req.params.id,async(row,db)=>{
    await requireMember(row,req.user.id,db);const item=await post(row.id,req.params.postId,db);
    const [result]=await db.query('INSERT INTO group_post_comments (post_id,user_id,content) VALUES (?,?,?)',[item.id,req.user.id,content]);
    if(await member(row.id,item.user_id,db)) await notifyGroup(db,item.user_id,req.user.id,'group_comment','Someone commented on your group post',row.id,item.id);
    return result;
  });res.status(201).json({id:result.insertId});
});
router.delete('/:id/posts/:postId/comments/:commentId', async(req,res) => {
  await transaction(req.params.id,async(row,db)=>{
    if(req.user.role!=='admin') await requireMember(row,req.user.id,db);
    const item=await post(row.id,req.params.postId,db);
    const [[comment]]=await db.query('SELECT user_id FROM group_post_comments WHERE id=? AND post_id=?',[id(req.params.commentId),item.id]);
    if(!comment) throw new HttpError(404,'Comment not found');
    if(![row.owner_id,item.user_id,comment.user_id].includes(req.user.id)&&req.user.role!=='admin') throw new HttpError(403,'Only the author, post author or owner can remove this comment');
    await db.query('DELETE FROM group_post_comments WHERE id=?',[id(req.params.commentId)]);
  });res.sendStatus(204);
});
router.delete('/:id/posts/:postId', async(req,res) => {
  await transaction(req.params.id,async(row,db)=>{
    const item=await post(row.id,req.params.postId,db);
    if(![row.owner_id,item.user_id].includes(req.user.id)&&req.user.role!=='admin') throw new HttpError(403,'Only the author, owner or admin can remove this post');
    await db.query('DELETE FROM group_posts WHERE id=?',[item.id]);
  });res.sendStatus(204);
});
router.delete('/:id', async(req,res) => {
  await transaction(req.params.id,async(row,db)=>{
    if(row.owner_id!==req.user.id&&req.user.role!=='admin') throw new HttpError(403,'Only the owner or admin can delete this group');
    await db.query('DELETE FROM community_groups WHERE id=?',[row.id]);
  });res.sendStatus(204);
});
module.exports=router;
