const express = require('express');
const router = express.Router();
const upload = require('../middleware/upload');
const { requireAuth } = require('../middleware/auth');
const { storeImage } = require('../services/image_storage');
const fs = require('node:fs/promises');

router.post('/', requireAuth, (req, res, next) => {
  upload.single('image')(req, res, async (err) => {
    if (err) {
      return res.status(400).json({ error: err.message });
    }
    if (!req.file) {
      return res.status(400).json({ error: 'No image file provided' });
    }

    try {
      res.status(201).json({ url: await storeImage(req.file) });
    } catch (error) {
      await fs.unlink(req.file.path).catch(() => {});
      next(error);
    }
  });
});

module.exports = router;
