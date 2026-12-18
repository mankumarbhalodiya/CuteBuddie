const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');

// User profile endpoints
router.get('/profile/:userId?', userController.getProfile);
router.put('/profile/:userId?', userController.updateProfile);

// User settings & preferences endpoints
router.get('/settings/:userId?', userController.getSettings);
router.put('/settings/:userId?', userController.updateSettings);

module.exports = router;
