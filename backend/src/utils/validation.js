class HttpError extends Error {
  constructor(status, message) { super(message); this.status = status; }
}
function text(value, name, max = 1000, optional = false) {
  if (optional && (value === undefined || value === null || value === '')) return null;
  if (typeof value !== 'string' || !value.trim() || value.trim().length > max) {
    throw new HttpError(400, `${name} must contain 1-${max} characters`);
  }
  return value.trim();
}
function id(value, name = 'id') {
  if (!/^\d+$/.test(String(value)) || !Number.isSafeInteger(Number(value)) || Number(value) < 1) {
    throw new HttpError(400, `Invalid ${name}`);
  }
  return Number(value);
}
function choice(value, choices, name) {
  if (!choices.includes(value)) throw new HttpError(400, `Invalid ${name}`);
  return value;
}
function page(value) { return value === undefined ? 1 : id(value, 'page'); }
function imagePath(value) {
  if (value === undefined || value === null || value === '') return null;
  if (typeof value === 'string' && value.length <= 255) {
    if (/^\/uploads\/[\w-]+\.(?:jpe?g|png|webp)$/i.test(value)) return value;
    // Cloudinary uploads and local uploads share this validator in posts/listings.
    // Accept only our upload folder in the configured cloud, never arbitrary URLs.
    const cloud = process.env.CLOUDINARY_CLOUD_NAME;
    if (cloud && /^[\w-]+$/.test(cloud)) {
      const prefix = `https://res.cloudinary.com/${cloud}/image/upload/`;
      if (value.startsWith(prefix) && /^(?:v\d+\/)?khet-khamar\/[\w-]+\.(?:jpe?g|png|webp)$/i.test(value.slice(prefix.length))) return value;
    }
  }
  throw new HttpError(400, 'Invalid uploaded image');
}
module.exports = { HttpError, text, id, choice, page, imagePath };
