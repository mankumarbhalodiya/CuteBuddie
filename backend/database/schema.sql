-- Create Database
CREATE DATABASE IF NOT EXISTS learning_roadmap_db;
USE learning_roadmap_db;

-- 1. Users Table
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(100) NOT NULL DEFAULT 'Cutebuddie Learner',
  email VARCHAR(150) UNIQUE NOT NULL DEFAULT 'learner@cutebuddie.dev',
  bio TEXT,
  avatar_url VARCHAR(255) DEFAULT '',
  active_roadmap VARCHAR(100) DEFAULT '',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- 2. User Skills Table
CREATE TABLE IF NOT EXISTS user_skills (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  skill_name VARCHAR(100) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_skill (user_id, skill_name)
);

-- 3. User Settings & Preferences Table
CREATE TABLE IF NOT EXISTS user_settings (
  user_id INT PRIMARY KEY,
  theme_mode VARCHAR(20) DEFAULT 'system',
  language VARCHAR(50) DEFAULT 'English',
  daily_learning_time VARCHAR(50) DEFAULT '1 hour',
  preferred_style VARCHAR(100) DEFAULT 'Hands-on Projects',
  primary_goal VARCHAR(100) DEFAULT 'Become job-ready',
  experience_level VARCHAR(50) DEFAULT 'Beginner',
  learning_reminders BOOLEAN DEFAULT TRUE,
  daily_reminder BOOLEAN DEFAULT TRUE,
  daily_reminder_time VARCHAR(20) DEFAULT '09:00 AM',
  roadmap_progress BOOLEAN DEFAULT TRUE,
  assessment_reminders BOOLEAN DEFAULT TRUE,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 4. Enrolled Courses & Progress Table
CREATE TABLE IF NOT EXISTS enrolled_courses (
  id VARCHAR(100) PRIMARY KEY,
  user_id INT NOT NULL,
  title VARCHAR(150) NOT NULL,
  language_name VARCHAR(100) NOT NULL,
  category VARCHAR(100) NOT NULL,
  description TEXT,
  difficulty VARCHAR(50) DEFAULT 'Beginner to Advanced',
  total_estimated_hours INT DEFAULT 72,
  enrolled_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  completed_phases_json JSON,
  quiz_score INT NULL,
  quiz_earned_points INT NULL,
  quiz_total_points INT NULL,
  quiz_level VARCHAR(50) NULL,
  quiz_completed_at TIMESTAMP NULL,
  is_active BOOLEAN DEFAULT FALSE,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 5. Assessment Results Table
CREATE TABLE IF NOT EXISTS assessment_results (
  id VARCHAR(100) PRIMARY KEY,
  user_id INT NOT NULL,
  assessment_id VARCHAR(100) NOT NULL,
  title VARCHAR(150) NOT NULL,
  category VARCHAR(100) NOT NULL,
  score_percentage INT NOT NULL,
  earned_points INT NOT NULL,
  total_points INT NOT NULL,
  level VARCHAR(50) NOT NULL,
  completed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  topic_breakdown_json JSON,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Seed Default User (ID: 1) if not exists
INSERT INTO users (id, username, email, bio, avatar_url, active_roadmap)
VALUES (1, 'Cutebuddie Learner', 'learner@cutebuddie.dev', 'Passionate developer learning new roadmaps daily.', '', '')
ON DUPLICATE KEY UPDATE id=id;

-- Seed Default User Settings
INSERT INTO user_settings (user_id, theme_mode, language, daily_learning_time, preferred_style, primary_goal, experience_level, learning_reminders, daily_reminder, daily_reminder_time, roadmap_progress, assessment_reminders)
VALUES (1, 'system', 'English', '1 hour', 'Hands-on Projects', 'Become job-ready', 'Beginner', TRUE, TRUE, '09:00 AM', TRUE, TRUE)
ON DUPLICATE KEY UPDATE user_id=user_id;
