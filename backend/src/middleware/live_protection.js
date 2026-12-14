// Small in-memory guard for the single-instance demo; restart resets counters.
// This is not a distributed rate limiter or a substitute for provider limits.
function liveProtection({ now = Date.now, windowMs = 600000, max = 30 } = {}) {
  const buckets = new Map();
  return (req, res, next) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Strict-Transport-Security', 'max-age=31536000');
    if (req.path.startsWith('/api/')) res.setHeader('Cache-Control', 'no-store');
    if (req.method !== 'POST' || !/^\/api\/auth\/(login|signup)\/?$/i.test(req.path)) return next();
    const time = now();
    for (const [key, bucket] of buckets) if (bucket.until <= time) buckets.delete(key);
    const key = req.ip;
    if (!buckets.has(key)) {
      // Bound memory without letting eviction reset an attacker's counter.
      if (buckets.size >= 10000) return res.status(429).json({ error: 'Please try again later.' });
      buckets.set(key, { count: 0, until: time + windowMs });
    }
    const bucket = buckets.get(key);
    if (++bucket.count > max) {
      res.setHeader('Retry-After', String(Math.ceil((bucket.until - time) / 1000)));
      return res.status(429).json({ error: 'Too many sign-in attempts. Please try again later.' });
    }
    next();
  };
}
module.exports = { liveProtection };
