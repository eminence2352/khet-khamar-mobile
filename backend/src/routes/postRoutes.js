const express = require('express');
const router = express.Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');
const { HttpError, text, id, imagePath } = require('../utils/validation');
const { notify } = require('../services/notifications');

// POST /api/posts — create a post (text required, images optional)
router.post('/', requireAuth, async (req, res) => {
  const { content, images } = req.body;
  text(content, 'Content', 10000);
  if (req.body.is_help_request != null && typeof req.body.is_help_request !== 'boolean') throw new HttpError(400, 'Invalid help request');
  if (Array.isArray(images)) {
    if (images.length > 4) throw new HttpError(400, 'At most four images per post');
    images.forEach(imagePath);
  }

  if (!content || typeof content !== 'string' || content.trim() === '') {
    return res.status(400).json({ error: 'content is required' });
  }
  if (images !== undefined && !Array.isArray(images)) {
    return res.status(400).json({ error: 'images must be an array of filenames' });
  }

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    const [result] = await conn.query(
      'INSERT INTO posts (user_id, content, is_help_request) VALUES (?, ?, ?)',
      [req.user.id, content.trim(), !!req.body.is_help_request]
    );
    const postId = result.insertId;

    if (images && images.length > 0) {
      const values = images.map((filename, index) => [postId, filename, index]);
      await conn.query(
        'INSERT INTO post_images (post_id, filename, display_order) VALUES ?',
        [values]
      );
    }

    const [[row]] = await conn.query(
      `SELECT p.created_at, u.name AS author_name, u.avatar_url AS author_avatar_url
       FROM posts p JOIN users u ON u.id = p.user_id
       WHERE p.id = ?`,
      [postId]
    );

    if (req.body.is_help_request) {
      await conn.query("INSERT INTO notifications (user_id,actor_id,kind,message,post_id) SELECT id,?,'help_request','A farmer is asking for expert help',? FROM users WHERE role='expert' AND is_banned=0 AND id<>?", [req.user.id,postId,req.user.id]);
    }
    await conn.commit();
    res.status(201).json({
      id: postId,
      user_id: req.user.id,
      author_name: row.author_name,
      author_avatar_url: row.author_avatar_url,
      content: content.trim(),
      is_help_request: !!req.body.is_help_request,
      images: images || [],
      like_count: 0,
      liked_by_me: false,
      comment_count: 0,
      created_at: row.created_at
    });
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ error: 'Failed to create post' });
  } finally {
    conn.release();
  }
});

// GET /api/posts — paginated feed, newest first; optional ?userId= to filter to one author
router.get('/', requireAuth, async (req, res) => {
  const page = Math.max(parseInt(req.query.page, 10) || 1, 1);
  const limit = 20;
  const offset = (page - 1) * limit;

  let userIdFilter = null;
  if (req.query.userId !== undefined) {
    userIdFilter = parseInt(req.query.userId, 10);
    if (!Number.isInteger(userIdFilter)) {
      return res.status(400).json({ error: 'userId must be an integer' });
    }
  }

  try {
    const filters = ['u.is_banned=0'];
    if (userIdFilter !== null) filters.push('p.user_id = ?');
    if (req.query.saved === 'true') filters.push('EXISTS(SELECT 1 FROM saved_posts sp WHERE sp.post_id=p.id AND sp.user_id=' + Number(req.user.id) + ')');
    if (req.query.following === 'true') filters.push('EXISTS(SELECT 1 FROM follows f WHERE f.followed_id=p.user_id AND f.follower_id=' + Number(req.user.id) + ')');
    const whereClause = 'WHERE ' + filters.join(' AND ');
    const params = userIdFilter !== null
      ? [req.user.id, req.user.id, userIdFilter, limit, offset]
      : [req.user.id, req.user.id, limit, offset];

    const [posts] = await pool.query(
      `SELECT p.id, p.content, p.created_at, p.user_id, p.is_help_request, u.name AS author_name, u.avatar_url AS author_avatar_url,
              (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id = p.id) AS like_count,
              EXISTS(SELECT 1 FROM post_likes pl2 WHERE pl2.post_id = p.id AND pl2.user_id = ?) AS liked_by_me,
              EXISTS(SELECT 1 FROM saved_posts sp WHERE sp.post_id=p.id AND sp.user_id=?) AS saved_by_me,
              (SELECT COUNT(*) FROM comments c WHERE c.post_id = p.id) AS comment_count
       FROM posts p
       JOIN users u ON u.id = p.user_id
       ${whereClause}
       ORDER BY p.created_at DESC, p.id DESC
       LIMIT ? OFFSET ?`,
      params
    );

    if (posts.length === 0) {
      return res.json({ posts: [], page, hasMore: false });
    }

    const postIds = posts.map(p => p.id);
    const [images] = await pool.query(
      `SELECT post_id, filename, display_order FROM post_images
       WHERE post_id IN (?) ORDER BY post_id, display_order`,
      [postIds]
    );

    const imagesByPost = {};
    for (const img of images) {
      if (!imagesByPost[img.post_id]) imagesByPost[img.post_id] = [];
      imagesByPost[img.post_id].push(img.filename);
    }

    const result = posts.map(p => ({
      ...p,
      liked_by_me: !!p.liked_by_me,
      saved_by_me: !!p.saved_by_me,
      images: imagesByPost[p.id] || []
    }));

    res.json({ posts: result, page, hasMore: posts.length === limit });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Failed to fetch posts' });
  }
});

// GET /api/posts/:id — one complete post for deep links such as help-request
// notifications. Keep this separate from the paginated feed so old posts stay
// reachable even after they have scrolled off page one.
router.get('/:id', requireAuth, async (req, res) => {
  const postId = id(req.params.id);
  const [[post]] = await pool.query(
    `SELECT p.id, p.content, p.created_at, p.user_id, p.is_help_request,
            u.name AS author_name, u.avatar_url AS author_avatar_url,
            (SELECT COUNT(*) FROM post_likes pl WHERE pl.post_id=p.id) AS like_count,
            EXISTS(SELECT 1 FROM post_likes pl WHERE pl.post_id=p.id AND pl.user_id=?) AS liked_by_me,
            EXISTS(SELECT 1 FROM saved_posts sp WHERE sp.post_id=p.id AND sp.user_id=?) AS saved_by_me,
            (SELECT COUNT(*) FROM comments c WHERE c.post_id=p.id) AS comment_count
       FROM posts p JOIN users u ON u.id=p.user_id
      WHERE p.id=? AND u.is_banned=0`,
    [req.user.id, req.user.id, postId],
  );
  if (!post) throw new HttpError(404, 'Post is no longer available');
  const [images] = await pool.query(
    'SELECT filename FROM post_images WHERE post_id=? ORDER BY display_order',
    [postId],
  );
  res.json({
    ...post,
    liked_by_me: !!post.liked_by_me,
    saved_by_me: !!post.saved_by_me,
    images: images.map(image => image.filename),
  });
});

// POST /api/posts/:id/like — toggle like
router.post('/:id/like', requireAuth, async (req, res) => {
  const postId = req.params.id;

  try {
    const [postRows] = await pool.query('SELECT id FROM posts WHERE id = ?', [postId]);
    if (postRows.length === 0) {
      return res.status(404).json({ error: 'Post not found' });
    }

    const [existing] = await pool.query(
      'SELECT 1 FROM post_likes WHERE post_id = ? AND user_id = ?',
      [postId, req.user.id]
    );

    let liked;
    if (existing.length > 0) {
      await pool.query('DELETE FROM post_likes WHERE post_id = ? AND user_id = ?', [postId, req.user.id]);
      liked = false;
    } else {
      await pool.query('INSERT INTO post_likes (post_id, user_id) VALUES (?, ?)', [postId, req.user.id]);
      liked = true;
    }

    const [[{ count }]] = await pool.query(
      'SELECT COUNT(*) AS count FROM post_likes WHERE post_id = ?',
      [postId]
    );

    res.json({ liked, likeCount: count });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Failed to toggle like' });
  }
});

// POST /api/posts/:id/comments — add a comment (optionally a reply to another comment)
router.post('/:id/comments', requireAuth, async (req, res) => {
  const postId = id(req.params.id);
  const { content, parent_comment_id } = req.body;
  text(content, 'Comment', 5000);
  if (parent_comment_id != null) id(parent_comment_id,'parent comment');

  if (!content || typeof content !== 'string' || content.trim() === '') {
    return res.status(400).json({ error: 'content is required' });
  }
  if (parent_comment_id !== undefined && parent_comment_id !== null &&
      !Number.isInteger(parent_comment_id)) {
    return res.status(400).json({ error: 'parent_comment_id must be an integer' });
  }

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [postRows] = await conn.query('SELECT id,user_id FROM posts WHERE id = ?', [postId]);
    if (postRows.length === 0) {
      throw new HttpError(404,'Post not found');
    }

    const recipients = new Set([postRows[0].user_id]);
    if (parent_comment_id) {
      const [parentRows] = await conn.query(
        'SELECT id,user_id FROM comments WHERE id = ? AND post_id = ?',
        [parent_comment_id, postId]
      );
      if (parentRows.length === 0) {
        throw new HttpError(404,'Parent comment not found on this post');
      }
      recipients.add(parentRows[0].user_id);
    }

    const [result] = await conn.query(
      'INSERT INTO comments (post_id, user_id, content, parent_comment_id) VALUES (?, ?, ?, ?)',
      [postId, req.user.id, content.trim(), parent_comment_id || null]
    );

    const [[row]] = await conn.query(
      `SELECT c.created_at, u.name AS author_name, u.avatar_url AS author_avatar_url
       FROM comments c JOIN users u ON u.id = c.user_id
       WHERE c.id = ?`,
      [result.insertId]
    );

    for (const recipient of recipients) await notify(recipient,req.user.id,'comment','Someone commented on your discussion',postId,conn);
    await conn.commit();
    res.status(201).json({
      id: result.insertId,
      post_id: Number(postId),
      user_id: req.user.id,
      author_name: row.author_name,
      author_avatar_url: row.author_avatar_url,
      content: content.trim(),
      parent_comment_id: parent_comment_id || null,
      created_at: row.created_at
    });
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally { conn.release(); }
});

// GET /api/posts/:id/comments — list comments, oldest first (flat list; client builds the reply tree)
router.get('/:id/comments', requireAuth, async (req, res) => {
  const postId = req.params.id;

  try {
    const [comments] = await pool.query(
      `SELECT c.id, c.post_id, c.content, c.created_at, c.user_id, c.parent_comment_id, u.name AS author_name, u.avatar_url AS author_avatar_url
       FROM comments c
       JOIN users u ON u.id = c.user_id
       WHERE c.post_id = ?
       ORDER BY c.created_at ASC`,
      [postId]
    );
    res.json({ comments });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Failed to fetch comments' });
  }
});

router.put('/:id/saved', requireAuth, async (req, res) => {
  const [[post]] = await pool.query('SELECT id FROM posts WHERE id=?', [id(req.params.id)]);
  if (!post) throw new HttpError(404, 'Post not found');
  await pool.query('INSERT IGNORE INTO saved_posts (user_id,post_id) VALUES (?,?)', [req.user.id,post.id]);
  res.json({ saved: true });
});
router.delete('/:id/saved', requireAuth, async (req, res) => {
  await pool.query('DELETE FROM saved_posts WHERE user_id=? AND post_id=?', [req.user.id,id(req.params.id)]);
  res.sendStatus(204);
});
router.delete('/:id', requireAuth, async (req, res) => {
  const [result] = await pool.query('DELETE FROM posts WHERE id=? AND user_id=?', [id(req.params.id),req.user.id]);
  if (!result.affectedRows) throw new HttpError(404, 'Your post was not found');
  res.sendStatus(204);
});
module.exports = router;
