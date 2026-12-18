const { pool } = require('../config/db');

// Get User Profile by User ID
async function getProfile(req, res) {
  const userId = req.params.userId || 1;
  try {
    const [userRows] = await pool.query('SELECT * FROM users WHERE id = ?', [userId]);
    if (userRows.length === 0) {
      return res.status(404).json({ error: 'User not found' });
    }

    const user = userRows[0];
    const [skillRows] = await pool.query('SELECT skill_name FROM user_skills WHERE user_id = ?', [userId]);
    const selectedSkills = skillRows.map((s) => s.skill_name);

    return res.json({
      id: user.id,
      username: user.username,
      email: user.email,
      bio: user.bio || '',
      avatarUrl: user.avatar_url || '',
      selectedSkills: selectedSkills,
      activeRoadmap: user.active_roadmap || '',
    });
  } catch (error) {
    console.error('getProfile error:', error);
    return res.status(500).json({ error: 'Database error fetching profile', details: error.message });
  }
}

// Update User Profile
async function updateProfile(req, res) {
  const userId = req.params.userId || 1;
  const { username, email, bio, avatarUrl, selectedSkills, activeRoadmap } = req.body;

  try {
    await pool.query(
      `UPDATE users 
       SET username = COALESCE(?, username), 
           email = COALESCE(?, email), 
           bio = COALESCE(?, bio), 
           avatar_url = COALESCE(?, avatar_url), 
           active_roadmap = COALESCE(?, active_roadmap)
       WHERE id = ?`,
      [username, email, bio, avatarUrl, activeRoadmap, userId]
    );

    // Update skills if provided
    if (Array.isArray(selectedSkills)) {
      await pool.query('DELETE FROM user_skills WHERE user_id = ?', [userId]);
      if (selectedSkills.length > 0) {
        const skillValues = selectedSkills.map((skill) => [userId, skill]);
        await pool.query('INSERT INTO user_skills (user_id, skill_name) VALUES ?', [skillValues]);
      }
    }

    return res.json({ success: true, message: 'Profile updated successfully' });
  } catch (error) {
    console.error('updateProfile error:', error);
    return res.status(500).json({ error: 'Database error updating profile', details: error.message });
  }
}

// Get User Settings (Preferences, Theme, Language, Notifications)
async function getSettings(req, res) {
  const userId = req.params.userId || 1;
  try {
    const [rows] = await pool.query('SELECT * FROM user_settings WHERE user_id = ?', [userId]);
    if (rows.length === 0) {
      return res.status(404).json({ error: 'Settings not found' });
    }
    const s = rows[0];
    return res.json({
      themeMode: s.theme_mode,
      language: s.language,
      learningPreferences: {
        dailyLearningTime: s.daily_learning_time,
        preferredStyle: s.preferred_style,
        primaryGoal: s.primary_goal,
        experienceLevel: s.experience_level,
      },
      notificationSettings: {
        learningReminders: Boolean(s.learning_reminders),
        dailyReminder: Boolean(s.daily_reminder),
        dailyReminderTime: s.daily_reminder_time,
        roadmapProgress: Boolean(s.roadmap_progress),
        assessmentReminders: Boolean(s.assessment_reminders),
      },
    });
  } catch (error) {
    console.error('getSettings error:', error);
    return res.status(500).json({ error: 'Database error fetching settings', details: error.message });
  }
}

// Update User Settings
async function updateSettings(req, res) {
  const userId = req.params.userId || 1;
  const { themeMode, language, learningPreferences, notificationSettings } = req.body;

  try {
    const updates = [];
    const values = [];

    if (themeMode !== undefined) {
      updates.push('theme_mode = ?');
      values.push(themeMode);
    }
    if (language !== undefined) {
      updates.push('language = ?');
      values.push(language);
    }
    if (learningPreferences) {
      if (learningPreferences.dailyLearningTime !== undefined) {
        updates.push('daily_learning_time = ?');
        values.push(learningPreferences.dailyLearningTime);
      }
      if (learningPreferences.preferredStyle !== undefined) {
        updates.push('preferred_style = ?');
        values.push(learningPreferences.preferredStyle);
      }
      if (learningPreferences.primaryGoal !== undefined) {
        updates.push('primary_goal = ?');
        values.push(learningPreferences.primaryGoal);
      }
      if (learningPreferences.experienceLevel !== undefined) {
        updates.push('experience_level = ?');
        values.push(learningPreferences.experienceLevel);
      }
    }
    if (notificationSettings) {
      if (notificationSettings.learningReminders !== undefined) {
        updates.push('learning_reminders = ?');
        values.push(notificationSettings.learningReminders);
      }
      if (notificationSettings.dailyReminder !== undefined) {
        updates.push('daily_reminder = ?');
        values.push(notificationSettings.dailyReminder);
      }
      if (notificationSettings.dailyReminderTime !== undefined) {
        updates.push('daily_reminder_time = ?');
        values.push(notificationSettings.dailyReminderTime);
      }
      if (notificationSettings.roadmapProgress !== undefined) {
        updates.push('roadmap_progress = ?');
        values.push(notificationSettings.roadmapProgress);
      }
      if (notificationSettings.assessmentReminders !== undefined) {
        updates.push('assessment_reminders = ?');
        values.push(notificationSettings.assessmentReminders);
      }
    }

    if (updates.length > 0) {
      values.push(userId);
      await pool.query(`UPDATE user_settings SET ${updates.join(', ')} WHERE user_id = ?`, values);
    }

    return res.json({ success: true, message: 'Settings updated successfully' });
  } catch (error) {
    console.error('updateSettings error:', error);
    return res.status(500).json({ error: 'Database error updating settings', details: error.message });
  }
}

module.exports = {
  getProfile,
  updateProfile,
  getSettings,
  updateSettings,
};
