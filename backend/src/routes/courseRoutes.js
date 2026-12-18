const express = require('express');
const router = express.Router();
const courseController = require('../controllers/courseController');

router.get('/courses/:userId?', courseController.getEnrolledCourses);
router.post('/courses/enroll', courseController.enrollCourse);
router.post('/courses/progress', courseController.updateMilestoneProgress);
router.post('/courses/quiz', courseController.saveQuizScore);

module.exports = router;
