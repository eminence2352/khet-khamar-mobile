// backend/src/routes/authRoutes.js
const express = require('express');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const pool = require('../db/pool');
const { requireAuth } = require('../middleware/auth');

const router = express.Router();

const ACCESS_EXPIRY = '20m';
const REFRESH_EXPIRY = '7d';

function signAccessToken(user) {
  return jwt.sign(
    { id: user.id, role: user.role },
    process.env.JWT_ACCESS_SECRET,
    { expiresIn: ACCESS_EXPIRY }
  );
}

function signRefreshToken(user) {
  return jwt.sign(
    { id: user.id },
    process.env.JWT_REFRESH_SECRET,
    { expiresIn: REFRESH_EXPIRY }
  );
}

// POST /api/auth/signup
router.post('/signup', async (req, res) => {
  const { name, email, phone, password, district } = req.body;

  if (!name || !email || !phone || !password) {
    return res.status(400).json({ error: 'name, email, phone, and password are required' });
  }

  try {
    const [existing] = await pool.query(
      'SELECT id FROM users WHERE email = ? OR phone = ?',
      [email, phone]
    );
    if (existing.length > 0) {
      return res.status(409).json({ error: 'Email or phone already registered' });
    }

    const passwordHash = await bcrypt.hash(password, 10);

    const [result] = await pool.query(
      `INSERT INTO users (name, email, phone, password_hash, district)
       VALUES (?, ?, ?, ?, ?)`,
      [name, email, phone, passwordHash, district || null]
    );

    const user = { id: result.insertId, role: 'basic' };
    const accessToken = signAccessToken(user);
    const refreshToken = signRefreshToken(user);

    res.status(201).json({ accessToken, refreshToken, user: { id: user.id, name, email, role: 'basic' } });
  } catch (err) {
    console.error('Signup error:', err);
    res.status(500).json({ error: 'Signup failed' });
  }
});

// POST /api/auth/login
router.post('/login', async (req, res) => {
  const { identifier, password } = req.body; // identifier = email or phone

  if (!identifier || !password) {
    return res.status(400).json({ error: 'identifier and password are required' });
  }

  try {
    const [rows] = await pool.query(
      'SELECT * FROM users WHERE email = ? OR phone = ?',
      [identifier, identifier]
    );
    const user = rows[0];
    if (!user) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    if (user.is_banned) {
      return res.status(403).json({ error: 'This account has been banned' });
    }

    const match = await bcrypt.compare(password, user.password_hash);
    if (!match) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const accessToken = signAccessToken(user);
    const refreshToken = signRefreshToken(user);

    res.json({
      accessToken,
      refreshToken,
      user: { id: user.id, name: user.name, email: user.email, role: user.role },
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ error: 'Login failed' });
  }
});

// POST /api/auth/refresh
router.post('/refresh', (req, res) => {
  const { refreshToken } = req.body;
  if (!refreshToken) {
    return res.status(400).json({ error: 'refreshToken is required' });
  }

  jwt.verify(refreshToken, process.env.JWT_REFRESH_SECRET, async (err, decoded) => {
    if (err) {
      return res.status(401).json({ error: 'Invalid or expired refresh token' });
    }

    try {
      const [rows] = await pool.query('SELECT id, role, is_banned FROM users WHERE id = ?', [decoded.id]);
      const user = rows[0];
      if (!user) {
        return res.status(401).json({ error: 'User no longer exists' });
      }
      if (user.is_banned) {
        return res.status(403).json({ error: 'This account has been banned' });
      }
      const accessToken = signAccessToken(user);
      res.json({ accessToken });
    } catch (dbErr) {
      console.error('Refresh error:', dbErr);
      res.status(500).json({ error: 'Refresh failed' });
    }
  });
});

// GET /api/auth/me — throwaway route to confirm requireAuth works. Remove once 1.3 is confirmed done, per your convention of not leaving debug scaffolding in the DoD-confirmed code.
router.get('/me', requireAuth, (req, res) => {
  res.json({ user: req.user });
});

module.exports = router;