const { test } = require('node:test');
const assert = require('node:assert/strict');
const { imagePath } = require('../src/utils/validation');

test('posts/listings/group photos accept local and configured Cloudinary uploads only', () => {
  const previous = process.env.CLOUDINARY_CLOUD_NAME;
  process.env.CLOUDINARY_CLOUD_NAME = 'fixture-cloud';
  try {
    for (const value of ['/uploads/example.png', 'https://res.cloudinary.com/fixture-cloud/image/upload/v123/khet-khamar/example.jpg']) {
      assert.equal(imagePath(value), value);
    }
    for (const value of ['https://evil.invalid/image.jpg', 'https://res.cloudinary.com/other/image/upload/v1/khet-khamar/a.jpg', 'https://res.cloudinary.com/fixture-cloud/image/upload/v1/khet-khamar/a.jpg?redirect=bad', '/uploads/../private.png', 'https://res.cloudinary.com/fixture-cloud/image/upload/v1/other/a.jpg']) {
      assert.throws(() => imagePath(value), /Invalid uploaded image/);
    }
    assert.equal(imagePath(null), null);
  } finally {
    if (previous === undefined) delete process.env.CLOUDINARY_CLOUD_NAME;
    else process.env.CLOUDINARY_CLOUD_NAME = previous;
  }
});
