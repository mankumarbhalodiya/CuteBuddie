const { pool } = require('../config/db');

// Get all assessment results for a user
async function getAssessmentResults(req, res) {
  const userId = req.params.userId || 1;
  try {
    const [rows] = await pool.query(
      'SELECT * FROM assessment_results WHERE user_id = ? ORDER BY completed_at DESC',
      [userId]
    );

    const results = rows.map((r) => ({
      id: r.id,
      userId: r.user_id,
      assessmentId: r.assessment_id,
      title: r.title,
      category: r.category,
      scorePercentage: r.score_percentage,
      earnedPoints: r.earned_points,
      totalPoints: r.total_points,
      level: r.level,
      completedAt: r.completed_at,
      topicBreakdown: typeof r.topic_breakdown_json === 'string'
        ? JSON.parse(r.topic_breakdown_json)
        : (r.topic_breakdown_json || []),
    }));

    return res.json(results);
  } catch (error) {
    console.error('getAssessmentResults error:', error);
    return res.status(500).json({ error: 'Database error fetching assessments', details: error.message });
  }
}

// Save assessment result
async function saveAssessmentResult(req, res) {
  const userId = req.body.userId || 1;
  const {
    id,
    assessmentId,
    title,
    category,
    scorePercentage,
    earnedPoints,
    totalPoints,
    level,
    topicBreakdown,
  } = req.body;

  try {
    const resultId = id || `res_${Date.now()}`;
    await pool.query(
      `INSERT INTO assessment_results 
        (id, user_id, assessment_id, title, category, score_percentage, earned_points, total_points, level, topic_breakdown_json)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE 
         score_percentage = VALUES(score_percentage),
         earned_points = VALUES(earned_points),
         total_points = VALUES(total_points),
         level = VALUES(level),
         topic_breakdown_json = VALUES(topic_breakdown_json),
         completed_at = CURRENT_TIMESTAMP`,
      [
        resultId,
        userId,
        assessmentId,
        title,
        category,
        scorePercentage,
        earnedPoints,
        totalPoints,
        level,
        JSON.stringify(topicBreakdown || []),
      ]
    );

    return res.json({ success: true, message: 'Assessment result saved successfully', id: resultId });
  } catch (error) {
    console.error('saveAssessmentResult error:', error);
    return res.status(500).json({ error: 'Database error saving assessment', details: error.message });
  }
}

module.exports = {
  getAssessmentResults,
  saveAssessmentResult,
};
