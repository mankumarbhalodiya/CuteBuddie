CREATE DATABASE IF NOT EXISTS learning_roadmap_db;
USE learning_roadmap_db;

-- Cleanly reset tables in reverse foreign-key order during init-db
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS projects;
DROP TABLE IF EXISTS learning_progress;
DROP TABLE IF EXISTS assessment_results;
DROP TABLE IF EXISTS assessments;
DROP TABLE IF EXISTS roadmap_stages;
DROP TABLE IF EXISTS roadmaps;
DROP TABLE IF EXISTS lessons;
DROP TABLE IF EXISTS courses;
DROP TABLE IF EXISTS user_settings;
DROP TABLE IF EXISTS user_skills;
DROP TABLE IF EXISTS skills;
DROP TABLE IF EXISTS password_resets;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS enrolled_courses;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. users
CREATE TABLE users (
  id INT PRIMARY KEY AUTO_INCREMENT,
  username VARCHAR(100) NOT NULL,
  email VARCHAR(150) UNIQUE NOT NULL,
  password VARCHAR(255) NULL,
  auth_provider VARCHAR(30) DEFAULT 'email',
  provider_id VARCHAR(255) NULL,
  bio TEXT,
  avatar_url TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 1b. password_resets (15-minute expiring reset links)
CREATE TABLE password_resets (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  token_hash VARCHAR(64) NOT NULL UNIQUE,
  expires_at DATETIME NOT NULL,
  used_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 2. skills
CREATE TABLE skills (
  id INT PRIMARY KEY AUTO_INCREMENT,
  skill_name VARCHAR(100) NOT NULL UNIQUE,
  category VARCHAR(100) NOT NULL,
  description TEXT
);

-- 3. user_skills
CREATE TABLE user_skills (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  skill_id INT NOT NULL,
  selected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY unique_user_skill (user_id, skill_id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

-- 4. user_settings
CREATE TABLE user_settings (
  user_id INT PRIMARY KEY,
  theme_mode VARCHAR(20) DEFAULT 'system',
  language VARCHAR(50) DEFAULT 'English',
  daily_learning_time VARCHAR(50) DEFAULT '1 hour',
  primary_goal VARCHAR(100) DEFAULT 'Become job-ready',
  experience_level VARCHAR(50) DEFAULT 'Beginner',
  user_role VARCHAR(60) NULL,
  interested_domain VARCHAR(80) NULL,
  notifications_enabled BOOLEAN DEFAULT TRUE,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 5. courses
CREATE TABLE courses (
  id INT PRIMARY KEY AUTO_INCREMENT,
  skill_id INT NOT NULL,
  title VARCHAR(150) NOT NULL,
  description TEXT,
  difficulty VARCHAR(50) DEFAULT 'Beginner',
  estimated_hours INT DEFAULT 20,
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

-- 6. lessons
CREATE TABLE lessons (
  id INT PRIMARY KEY AUTO_INCREMENT,
  course_id INT NOT NULL,
  title VARCHAR(150) NOT NULL,
  content TEXT,
  video_url VARCHAR(255) DEFAULT '',
  lesson_order INT NOT NULL,
  FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
);

-- 7. roadmaps
CREATE TABLE roadmaps (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  skill_id INT NOT NULL,
  title VARCHAR(150) NOT NULL,
  level VARCHAR(50) DEFAULT 'Beginner',
  progress INT DEFAULT 0,
  is_active BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

-- 8. roadmap_stages
CREATE TABLE roadmap_stages (
  id INT PRIMARY KEY AUTO_INCREMENT,
  roadmap_id INT NOT NULL,
  title VARCHAR(150) NOT NULL,
  description TEXT,
  stage_order INT NOT NULL,
  status VARCHAR(30) DEFAULT 'Not Started',
  FOREIGN KEY (roadmap_id) REFERENCES roadmaps(id) ON DELETE CASCADE
);

-- 9. assessments
CREATE TABLE assessments (
  id INT PRIMARY KEY AUTO_INCREMENT,
  skill_id INT NOT NULL,
  question TEXT NOT NULL,
  option_a VARCHAR(255) NOT NULL,
  option_b VARCHAR(255) NOT NULL,
  option_c VARCHAR(255) NOT NULL,
  option_d VARCHAR(255) NOT NULL,
  correct_answer VARCHAR(10) NOT NULL,
  difficulty VARCHAR(30) DEFAULT 'Easy',
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

-- 10. assessment_results
CREATE TABLE assessment_results (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  skill_id INT NOT NULL,
  score INT NOT NULL,
  total_score INT NOT NULL,
  percentage DECIMAL(5,2) NOT NULL,
  level VARCHAR(50) NOT NULL,
  completed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

-- 11. learning_progress
CREATE TABLE learning_progress (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  lesson_id INT NOT NULL,
  completed BOOLEAN DEFAULT FALSE,
  progress_percentage INT DEFAULT 0,
  last_position INT DEFAULT 0,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY unique_user_lesson (user_id, lesson_id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE CASCADE
);

-- 12. projects
CREATE TABLE projects (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  roadmap_id INT NOT NULL,
  title VARCHAR(150) NOT NULL,
  description TEXT,
  status VARCHAR(30) DEFAULT 'Not Started',
  completed_at TIMESTAMP NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (roadmap_id) REFERENCES roadmaps(id) ON DELETE CASCADE
);

-- =========================================================
-- Realistic Seed Data
-- =========================================================

-- Seed User 1 (password is 'Root@123' hashed with scrypt)
INSERT INTO users (id, username, email, password, bio, avatar_url) VALUES
(1, 'ManBhalodiya', 'manbhalodiya22@gmail.com', 'salt123456:cf55087cecb0b1dda3deefb9b2abb10dc3acf962502eae485a8393ef38bc81eb', 'Passionate developer building cross-platform Flutter apps with MySQL.', '');

INSERT INTO skills (id, skill_name, category, description) VALUES
(1, 'Flutter Developer', 'Mobile Development', 'Build natively compiled apps for mobile, web, and desktop from a single Dart codebase.'),
(2, 'Python Developer', 'Backend & AI', 'Master Python fundamentals, REST APIs, data structures, and automation.'),
(3, 'JavaScript Developer', 'Web Development', 'Build interactive web apps and Node.js backend services.');

INSERT INTO user_skills (user_id, skill_id) VALUES
(1, 1),
(1, 2);

INSERT INTO user_settings (user_id, theme_mode, language, daily_learning_time, primary_goal, experience_level, notifications_enabled) VALUES
(1, 'system', 'English', '1 hour', 'Become job-ready', 'Some experience', TRUE);

INSERT INTO courses (id, skill_id, title, description, difficulty, estimated_hours) VALUES
(1, 1, 'Flutter & Dart Foundations', 'Widgets, layouts, state management, and navigation.', 'Beginner', 24),
(2, 1, 'Flutter REST API & MySQL Sync', 'Connect Flutter apps to Node.js and MySQL over HTTP.', 'Intermediate', 18),
(3, 2, 'Python Core & OOP', 'Functions, modules, classes, and file handling.', 'Beginner', 20);

INSERT INTO lessons (id, course_id, title, content, video_url, lesson_order) VALUES
(1, 1, 'Dart Basics & Null Safety', 'Variables, types, functions, and sound null safety in Dart.', 'https://example.com/videos/dart-basics', 1),
(2, 1, 'Stateless vs Stateful Widgets', 'Understanding widget trees, build context, and setState.', 'https://example.com/videos/widgets', 2),
(3, 2, 'HTTP Requests with package:http', 'Fetching and posting JSON data from a REST API.', 'https://example.com/videos/flutter-http', 1),
(4, 3, 'Python Data Structures', 'Lists, tuples, sets, and dictionaries in practice.', 'https://example.com/videos/python-ds', 1);

INSERT INTO roadmaps (id, user_id, skill_id, title, level, progress, is_active) VALUES
(1, 1, 1, 'Flutter Developer', 'Intermediate', 50, TRUE),
(2, 1, 2, 'Python Developer', 'Beginner', 25, FALSE);

INSERT INTO roadmap_stages (roadmap_id, title, description, stage_order, status) VALUES
(1, 'Dart & UI Fundamentals', 'Master Dart syntax, layouts, and Material widgets.', 1, 'Completed'),
(1, 'State & Navigation', 'Build multi-screen apps with clean state management.', 2, 'Completed'),
(1, 'Networking & MySQL Backend', 'Sync app state with a Node.js + MySQL REST API.', 3, 'In Progress'),
(1, 'Testing & Deployment', 'Write widget tests and publish to Play Store.', 4, 'Not Started'),
(2, 'Python Syntax & Control Flow', 'Loops, functions, and virtual environments.', 1, 'Completed'),
(2, 'APIs & Databases', 'Build backend services with Python and SQL.', 2, 'Not Started');

INSERT INTO assessments (skill_id, question, option_a, option_b, option_c, option_d, correct_answer, difficulty) VALUES
(1, 'Which widget is used for immutable UI in Flutter?', 'StatefulWidget', 'StatelessWidget', 'InheritedWidget', 'StreamBuilder', 'B', 'Easy'),
(1, 'Which keyword marks a function as asynchronous in Dart?', 'await', 'future', 'async', 'defer', 'C', 'Easy'),
(1, 'What method triggers a UI rebuild inside a State class?', 'rebuild()', 'refresh()', 'setState()', 'update()', 'C', 'Medium'),
(2, 'Which keyword defines a function in Python?', 'func', 'def', 'function', 'lambda', 'B', 'Easy');

INSERT INTO assessment_results (user_id, skill_id, score, total_score, percentage, level) VALUES
(1, 1, 17, 20, 85.00, 'Intermediate');

INSERT INTO learning_progress (user_id, lesson_id, completed, progress_percentage, last_position) VALUES
(1, 1, TRUE, 100, 600),
(1, 2, TRUE, 100, 720),
(1, 3, FALSE, 45, 210);

INSERT INTO projects (user_id, roadmap_id, title, description, status) VALUES
(1, 1, 'CuteBuddie Roadmap App', 'Cross-platform Flutter app synced with Node.js and MySQL.', 'In Progress');

-- =========================================================
-- Simple, Human-Readable Views for phpMyAdmin
-- =========================================================

CREATE OR REPLACE VIEW v_user_summary AS
SELECT
  u.id AS user_id,
  u.username,
  u.email,
  u.auth_provider,
  us.theme_mode,
  us.language,
  us.daily_learning_time,
  us.primary_goal,
  us.experience_level,
  u.created_at
FROM users u
LEFT JOIN user_settings us ON us.user_id = u.id;

CREATE OR REPLACE VIEW v_roadmap_progress AS
SELECT
  r.id AS roadmap_id,
  u.username,
  u.email,
  r.title AS roadmap_title,
  s.skill_name,
  r.level,
  r.progress AS progress_percent,
  r.is_active,
  SUM(CASE WHEN rs.status = 'Completed' THEN 1 ELSE 0 END) AS completed_stages,
  COUNT(rs.id) AS total_stages
FROM roadmaps r
JOIN users u ON u.id = r.user_id
JOIN skills s ON s.id = r.skill_id
LEFT JOIN roadmap_stages rs ON rs.roadmap_id = r.id
GROUP BY r.id, u.username, u.email, r.title, s.skill_name, r.level, r.progress, r.is_active;

CREATE OR REPLACE VIEW v_assessment_history AS
SELECT
  ar.id AS result_id,
  u.username,
  u.email,
  s.skill_name,
  ar.score,
  ar.total_score,
  ar.percentage,
  ar.level,
  ar.completed_at
FROM assessment_results ar
JOIN users u ON u.id = ar.user_id
JOIN skills s ON s.id = ar.skill_id;
