const fs = require('node:fs/promises');
const { HttpError } = require('../utils/validation');

async function storeImage(file, { env = process.env, cloud } = {}) {
  const bytes = await fs.readFile(file.path);
  const png = bytes.subarray(0, 8).equals(Buffer.from([137,80,78,71,13,10,26,10]));
  const jpeg = bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255;
  const webp = bytes.toString('ascii',0,4) === 'RIFF' && bytes.toString('ascii',8,12) === 'WEBP';
  if (!{ 'image/png': png, 'image/jpeg': jpeg, 'image/webp': webp }[file.mimetype]) {
    throw new HttpError(400, 'This file is not a supported image');
  }
  const driver = env.UPLOAD_DRIVER || 'local';
  if (driver === 'local') {
    if (env.NODE_ENV === 'production') throw new Error('Live uploads require persistent cloud storage');
    return `/uploads/${file.filename}`;
  }
  if (driver !== 'cloudinary') throw new Error('Unknown upload driver');
  if (!env.CLOUDINARY_CLOUD_NAME || !env.CLOUDINARY_API_KEY || !env.CLOUDINARY_API_SECRET) throw new Error('Cloudinary credentials are missing');
  const client = cloud || require('cloudinary').v2;
  const result = await client.uploader.upload(file.path, {
    cloud_name: env.CLOUDINARY_CLOUD_NAME, api_key: env.CLOUDINARY_API_KEY,
    api_secret: env.CLOUDINARY_API_SECRET, resource_type: 'image',
    folder: 'khet-khamar', public_id: file.filename.replace(/\.[^.]+$/, ''),
    overwrite: false, timeout: 60000,
  });
  if (!result.secure_url?.startsWith('https://')) throw new Error('Image service returned an invalid URL');
  await fs.unlink(file.path).catch(() => {});
  return result.secure_url;
}
module.exports = { storeImage };
