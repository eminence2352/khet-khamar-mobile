const pool = require('../db/pool');
async function notify(userId, actorId, kind, message, postId = null, db = pool) {
  if (userId === actorId) return;
  await db.query('INSERT INTO notifications (user_id,actor_id,kind,message,post_id) VALUES (?,?,?,?,?)', [userId, actorId, kind, message, postId]);
}
module.exports = { notify };
