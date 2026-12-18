const express = require('express');
const router = express.Router();
const assessmentController = require('../controllers/assessmentController');

router.get('/assessments/:userId?', assessmentController.getAssessmentResults);
router.post('/assessments/submit', assessmentController.saveAssessmentResult);

module.exports = router;
