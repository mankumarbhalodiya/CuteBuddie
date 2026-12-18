const { pool } = require('../config/db');

// Get all enrolled courses for a user
async function getEnrolledCourses(req, res) {
  const userId = req.params.userId || 1;
  try {
    const [rows] = await pool.query('SELECT * FROM enrolled_courses WHERE user_id = ?', [userId]);
    const courses = rows.map((r) => ({
      id: r.id,
      userId: r.user_id,
      title: r.title,
      languageName: r.language_name,
      category: r.category,
      description: r.description,
      difficulty: r.difficulty,
      totalEstimatedHours: r.total_estimated_hours,
      enrolledAt: r.enrolled_at,
      completedPhaseIndices: typeof r.completed_phases_json === 'string' 
        ? JSON.parse(r.completed_phases_json) 
        : (r.completed_phases_json || []),
      quizScore: r.quiz_score,
      quizEarnedPoints: r.quiz_earned_points,
      quizTotalPoints: r.quiz_total_points,
      quizLevel: r.quiz_level,
      quizCompletedAt: r.quiz_completed_at,
      isActive: Boolean(r.is_active),
    }));

    return res.json(courses);
  } catch (error) {
    console.error('getEnrolledCourses error:', error);
    return res.status(500).json({ error: 'Database error fetching courses', details: error.message });
  }
}

// Enroll or create a course record
async function enrollCourse(req, res) {
  const userId = req.body.userId || 1;
  const {
    id,
    title,
    languageName,
    category,
    description,
    difficulty,
    totalEstimatedHours,
    isActive,
  } = req.body;

  try {
    await pool.query(
      `INSERT INTO enrolled_courses 
        (id, user_id, title, language_name, category, description, difficulty, total_estimated_hours, is_active, completed_phases_json)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE 
         title = VALUES(title),
         language_name = VALUES(language_name),
         category = VALUES(category),
         description = VALUES(description),
         difficulty = VALUES(difficulty),
         total_estimated_hours = VALUES(total_estimated_hours),
         is_active = VALUES(is_active)`,
      [
        id,
        userId,
        title,
        languageName,
        category,
        description || '',
        difficulty || 'Beginner to Advanced',
        totalEstimatedHours || 72,
        Boolean(isActive),
        JSON.stringify([]),
      ]
    );

    return res.json({ success: true, message: 'Enrolled in course successfully' });
  } catch (error) {
    console.error('enrollCourse error:', error);
    return res.status(500).json({ error: 'Database error enrolling in course', details: error.message });
  }
}

// Update milestone progress for an enrolled course
async function updateMilestoneProgress(req, res) {
  const userId = req.body.userId || 1;
  const { courseId, completedPhaseIndices } = req.body;

  try {
    await pool.query(
      'UPDATE enrolled_courses SET completed_phases_json = ? WHERE id = ? AND user_id = ?',
      [JSON.stringify(completedPhaseIndices || []), courseId, userId]
    );
    return res.json({ success: true, message: 'Milestone progress saved' });
  } catch (error) {
    console.error('updateMilestoneProgress error:', error);
    return res.status(500).json({ error: 'Database error updating progress', details: error.message });
  }
}

// Save Quiz Marks
async function saveQuizScore(req, res) {
  const userId = req.body.userId || 1;
  const { courseId, quizScore, quizEarnedPoints, quizTotalPoints, quizLevel } = req.body;

  try {
    await pool.query(
      `UPDATE enrolled_courses 
       SET quiz_score = ?, 
           quiz_earned_points = ?, 
           quiz_total_points = ?, 
           quiz_level = ?, 
           quiz_completed_at = CURRENT_TIMESTAMP 
       WHERE id = ? AND user_id = ?`,
      [quizScore, quizEarnedPoints, quizTotalPoints, quizLevel, courseId, userId]
    );
    return res.json({ success: true, message: 'Quiz score saved' });
  } catch (error) {
    console.error('saveQuizScore error:', error);
    return res.status(500).json({ error: 'Database error saving quiz score', details: error.message });
  }
}

module.exports = {
  getEnrolledCourses,
  enrollCourse,
  updateMilestoneProgress,
  saveQuizScore,
};
