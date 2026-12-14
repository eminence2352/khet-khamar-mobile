const express = require('express');
const router = express.Router();
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');

// DELETE /api/comments/:id — deletable by comment author OR the post's author
router.delete('/:id', requireAuth, async (req, res) => {
  const commentId = req.params.id;

  try {
    const [rows] = await pool.query(
      `SELECT c.id, c.user_id AS comment_owner_id, p.user_id AS post_owner_id
       FROM comments c
       JOIN posts p ON p.id = c.post_id
       WHERE c.id = ?`,
      [commentId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ error: 'Comment not found' });
    }

    const { comment_owner_id, post_owner_id } = rows[0];
    if (req.user.id !== comment_owner_id && req.user.id !== post_owner_id) {
      return res.status(403).json({ error: 'Not authorized to delete this comment' });
    }

    await pool.query('DELETE FROM comments WHERE id = ?', [commentId]);
    res.status(204).send();
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Failed to delete comment' });
  }
});

module.exports = router;