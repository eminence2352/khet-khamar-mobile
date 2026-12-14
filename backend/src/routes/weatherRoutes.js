const router = require('express').Router();
const { requireAuth } = require('../middleware/auth');
const { forecast } = require('../services/weather');
router.get('/', requireAuth, async (req, res) => res.json(await forecast(req.query.district || 'Dhaka')));
module.exports = router;
