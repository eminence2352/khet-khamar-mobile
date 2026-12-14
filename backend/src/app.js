require('dotenv').config({ path: process.env.ENV_FILE || require('node:path').join(__dirname, '../.env') });
if (!process.env.JWT_ACCESS_SECRET || !process.env.JWT_REFRESH_SECRET) throw new Error('JWT secrets must be configured in backend/.env');
const express = require('express');
const cors = require('cors');
const path = require('node:path');
const app = express();
if (process.env.NODE_ENV === 'production') {
  for (const name of ['JWT_ACCESS_SECRET', 'JWT_REFRESH_SECRET']) {
    if (process.env[name].length < 32) throw new Error('Live JWT secrets must be at least 32 characters');
  }
  if (process.env.JWT_ACCESS_SECRET === process.env.JWT_REFRESH_SECRET) throw new Error('Use separate live JWT secrets');
  if (process.env.UPLOAD_DRIVER !== 'cloudinary') throw new Error('Live uploads require UPLOAD_DRIVER=cloudinary');
  app.set('trust proxy', 1);
}
app.disable('x-powered-by');
app.use(cors({ origin: process.env.NODE_ENV === 'production' ? (process.env.CORS_ORIGINS?.split(',').map(s => s.trim()) || false) : true }));
app.use(express.json({ limit: '100kb' }));
app.get('/api/health', (req, res) => res.json({ status: 'ok', timestamp: new Date().toISOString() }));
app.use('/admin', express.static(path.join(__dirname, '../public/admin')));
app.use('/api/admin', require('./routes/adminRoutes'));
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));
app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/users', require('./routes/userRoutes'));
app.use('/api/posts', require('./routes/postRoutes'));
app.use('/api/comments', require('./routes/commentRoutes'));
app.use('/api/uploads', require('./routes/uploadRoutes'));
app.use('/api/messages', require('./routes/messageRoutes'));
app.use('/api/groups', require('./routes/groupRoutes'));
app.use('/api/community', require('./routes/communityRoutes'));
app.use('/api/weather', require('./routes/weatherRoutes'));
app.use('/api/news', require('./routes/newsRoutes'));
app.use('/api/listings', require('./routes/marketplaceRoutes'));
app.use('/api/sellers/:sellerId/reviews', require('./routes/reviewRoutes'));
app.use((req, res) => res.status(404).json({ error: 'Not found' }));
app.use((error, req, res, next) => {
  if (res.headersSent) return next(error);
  const status = error.status || (error.code === 'ER_DUP_ENTRY' ? 409 : 500);
  if (status >= 500) console.error('Request failed:', error.code || error.name);
  res.status(status).json({ error: status >= 500 ? 'Server error. Please try again.' : error.code === 'ER_DUP_ENTRY' ? 'Already exists' : error.message });
});
module.exports = app;
