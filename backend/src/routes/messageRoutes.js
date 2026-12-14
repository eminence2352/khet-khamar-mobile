const router = require('express').Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const { HttpError, text, id, page } = require('../utils/validation');
router.use(requireAuth);

// Listing threads stay private to the buyer and seller, including after sale/deletion.
async function threadFor(db, threadId, me, other) {
  const [[thread]] = await db.query(`SELECT t.*,l.title,l.price,l.unit,l.image_url,l.status
    FROM marketplace_threads t LEFT JOIN listings l ON l.id=t.listing_id
    WHERE t.id=? AND ((t.buyer_id=? AND t.seller_id=?) OR (t.buyer_id=? AND t.seller_id=?))`,
    [threadId,me,other,other,me]);
  if (!thread) throw new HttpError(404, 'Conversation not found');
  return {...thread,title:thread.title || thread.listing_title,status:thread.status || 'deleted'};
}
router.get('/unread', async(req,res) => {
  const [[count]] = await pool.query('SELECT COUNT(*) AS unread FROM messages WHERE recipient_id=? AND is_read=0',[req.user.id]);
  const [[latest]] = await pool.query(`SELECT m.id,m.sender_id,m.thread_id,m.content,u.name FROM messages m
    JOIN users u ON u.id=m.sender_id WHERE m.recipient_id=? AND m.is_read=0 ORDER BY m.id DESC LIMIT 1`,[req.user.id]);
  res.json({unread:Number(count.unread),latest:latest || null});
});
router.post('/marketplace/:listingId', async(req,res) => {
  const listingId=id(req.params.listingId),db=await pool.getConnection();
  try {
    await db.beginTransaction();
    const [[listing]]=await db.query(`SELECT l.* FROM listings l JOIN users u ON u.id=l.seller_id
      WHERE l.id=? AND u.is_banned=0 FOR UPDATE`,[listingId]);
    if(!listing) throw new HttpError(404,'Listing not found');
    if(listing.seller_id===req.user.id) throw new HttpError(400,'This is your listing');
    const [[existing]]=await db.query('SELECT id FROM marketplace_threads WHERE listing_id=? AND buyer_id=?',[listingId,req.user.id]);
    let threadId=existing?.id;
    if(!threadId) {
      if(listing.status!=='active') throw new HttpError(409,'This item has been sold');
      const [created]=await db.query('INSERT INTO marketplace_threads (listing_id,buyer_id,seller_id,listing_title) VALUES (?,?,?,?)',[listingId,req.user.id,listing.seller_id,listing.title]);
      threadId=created.insertId;
    }
    await db.commit(); res.status(existing?200:201).json({thread_id:threadId,user_id:listing.seller_id});
  } catch(e) {await db.rollback();throw e;} finally {db.release();}
});
router.get('/',async(req,res)=>{
  const current=page(req.query.page);
  const [rows]=await pool.query(`SELECT u.id,u.name,u.avatar_url,u.is_banned,m.thread_id,
    m.content AS last_message,m.created_at,t.listing_id,COALESCE(l.title,t.listing_title) AS listing_title,
    l.image_url AS listing_image,l.status AS listing_status,
    (SELECT COUNT(*) FROM messages unread WHERE unread.sender_id=u.id AND unread.recipient_id=?
      AND unread.thread_id <=> m.thread_id AND unread.is_read=0) AS unread
    FROM messages m JOIN users u ON u.id=IF(m.sender_id=?,m.recipient_id,m.sender_id)
    LEFT JOIN marketplace_threads t ON t.id=m.thread_id LEFT JOIN listings l ON l.id=t.listing_id
    WHERE (m.sender_id=? OR m.recipient_id=?) AND m.id=(SELECT MAX(last.id) FROM messages last
      WHERE ((last.sender_id=? AND last.recipient_id=u.id) OR (last.sender_id=u.id AND last.recipient_id=?))
      AND last.thread_id <=> m.thread_id)
    ORDER BY m.id DESC LIMIT 21 OFFSET ?`,[req.user.id,req.user.id,req.user.id,req.user.id,req.user.id,req.user.id,(current-1)*20]);
  res.json({conversations:rows.slice(0,20).map(r=>({...r,unread:Number(r.unread)})),hasMore:rows.length>20});
});
router.get('/:id',async(req,res)=>{
  const other=id(req.params.id);
  if(other===req.user.id)throw new HttpError(400,'Choose another user');
  const threadId=req.query.thread_id==null?null:id(req.query.thread_id,'thread');
  const thread=threadId==null?null:await threadFor(pool,threadId,req.user.id,other);
  const [[person]]=await pool.query('SELECT id,name,avatar_url,is_banned FROM users WHERE id=?',[other]);
  if(!person)throw new HttpError(404,'User not found');
  const [[connection]]=await pool.query("SELECT id FROM connections WHERE low_id=? AND high_id=? AND status='accepted'",[Math.min(other,req.user.id),Math.max(other,req.user.id)]);
  if(req.query.after&&req.query.before)throw new HttpError(400,'Use either after or before');
  let condition='',args=[];
  if(req.query.after){condition=' AND id>?';args=[id(req.query.after,'cursor')];}
  if(req.query.before){condition=' AND id<?';args=[id(req.query.before,'cursor')];}
  const [rows]=await pool.query(`SELECT * FROM messages WHERE ((sender_id=? AND recipient_id=?) OR (sender_id=? AND recipient_id=?))
    AND thread_id <=> ? ${condition} ORDER BY id ${req.query.after?'ASC':'DESC'} LIMIT 51`,[req.user.id,other,other,req.user.id,threadId,...args]);
  const selected=rows.slice(0,50);
  res.json({messages:req.query.after?selected:selected.reverse(),hasMore:rows.length>50,can_send:!!(thread||connection)&&!person.is_banned,thread,person:{id:person.id,name:person.name,avatar_url:person.avatar_url}});
});
router.post('/:id',async(req,res)=>{
  const other=id(req.params.id),content=text(req.body.content,'Message',2000);
  const threadId=req.body.thread_id==null?null:id(req.body.thread_id,'thread');
  const db=await pool.getConnection();
  try{
    await db.beginTransaction();
    const [[person]]=await db.query('SELECT id FROM users WHERE id=? AND is_banned=0 FOR UPDATE',[other]);
    if(!person||other===req.user.id)throw new HttpError(403,'Messaging unavailable');
    if(threadId!=null)await threadFor(db,threadId,req.user.id,other);
    else {
      const [[connection]]=await db.query("SELECT id FROM connections WHERE low_id=? AND high_id=? AND status='accepted' FOR UPDATE",[Math.min(other,req.user.id),Math.max(other,req.user.id)]);
      if(!connection)throw new HttpError(403,'Messaging is available to accepted connections');
    }
    const [result]=await db.query('INSERT INTO messages (sender_id,recipient_id,content,thread_id) VALUES (?,?,?,?)',[req.user.id,other,content,threadId]);
    const [[message]]=await db.query('SELECT * FROM messages WHERE id=?',[result.insertId]);
    await db.commit();res.status(201).json(message);
  }catch(e){await db.rollback();throw e;}finally{db.release();}
});
router.put('/:id/read',async(req,res)=>{
  const other=id(req.params.id),threadId=req.body.thread_id==null?null:id(req.body.thread_id,'thread');
  if(threadId!=null)await threadFor(pool,threadId,req.user.id,other);
  await pool.query('UPDATE messages SET is_read=1 WHERE sender_id=? AND recipient_id=? AND thread_id <=> ? AND id<=?',[other,req.user.id,threadId,id(req.body.through_id,'message cursor')]);
  res.json({read:true});
});
module.exports=router;
