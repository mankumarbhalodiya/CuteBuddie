# Improved Backend & MySQL Database Structure

Minimal Node.js (`node:http`, `node:crypto`) + MySQL (`mysql2`) backend for the **Cutebuddie Learning Roadmap** app.

---

## 1. Backend File Structure

```text
backend/
├── .env            # MySQL credentials & port
├── package.json    # Single dependency: mysql2
├── db.js           # MySQL connection pool & schema initializer
├── server.js       # Native HTTP REST API (0.0.0.0:5000)
├── schema.sql      # 12-table normalized schema & seed data
└── SQL_README.md   # Database & API documentation
```

---

## 2. MySQL Database Schema (`learning_roadmap_db`)

Defined in `schema.sql`:

1. **`users`** — User accounts with `scrypt` hashed passwords, profile info (`username`, `email`, `bio`, `avatar_url`).
2. **`skills`** — Available learning skills (`skill_name`, `category`, `description`).
3. **`user_skills`** — Skills selected by each user (`user_id`, `skill_id`, `selected_at`).
4. **`user_settings`** — Theme, language, daily learning time, primary goal, experience level, notifications.
5. **`courses`** — Courses belonging to each skill (`skill_id`, `title`, `difficulty`, `estimated_hours`).
6. **`lessons`** — Individual ordered lessons within a course (`course_id`, `title`, `content`, `video_url`, `lesson_order`).
7. **`roadmaps`** — Personalized user roadmaps (`user_id`, `skill_id`, `title`, `level`, `progress`, `is_active`).
8. **`roadmap_stages`** — Individual stages for each roadmap (`roadmap_id`, `title`, `description`, `stage_order`, `status`).
9. **`assessments`** — Assessment questions per skill (`skill_id`, `question`, `option_a`..`option_d`, `correct_answer`, `difficulty`).
10. **`assessment_results`** — Full history of completed assessments (`user_id`, `skill_id`, `score`, `total_score`, `percentage`, `level`, `completed_at`).
11. **`learning_progress`** — Per-lesson completion, percentage, and last video position (`user_id`, `lesson_id`, `completed`, `progress_percentage`, `last_position`).
12. **`projects`** — Learning projects assigned to a user's roadmap (`user_id`, `roadmap_id`, `title`, `description`, `status`, `completed_at`).

---

## 3. REST API Endpoints (`server.js`)

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/api/health` | Check server status |
| `POST` | `/api/register` | Register a new user (hashes password with `scrypt`) |
| `POST` | `/api/login` | Authenticate user against hashed password |
| `GET` | `/api/profile/:userId` | Get user profile, selected skills, and active roadmap |
| `PUT` | `/api/profile/:userId` | Update profile and selected skills |
| `GET` | `/api/skills` | List available skills |
| `POST` | `/api/user-skills` | Save selected skills for a user |
| `GET` | `/api/settings/:userId` | Get user settings |
| `PUT` | `/api/settings/:userId` | Update user settings |
| `GET` | `/api/courses/:skillId` | Get courses by skill |
| `GET` | `/api/lessons/:courseId` | Get ordered lessons for a course |
| `GET` | `/api/roadmaps/:userId` | Get user roadmaps with stages |
| `POST` | `/api/roadmaps` | Create or activate a roadmap |
| `POST` | `/api/roadmaps/stage-progress` | Update roadmap stage completion & recalculate progress |
| `GET` | `/api/assessments/:skillId` | Get assessment questions (omits `correct_answer`) |
| `POST` | `/api/assessments/submit` | Grade answers server-side or save result to history |
| `GET` | `/api/assessment-results/:userId` | Get user's assessment history |
| `POST` | `/api/progress` | Save lesson progress & video position |
| `GET` | `/api/progress/:userId` | Get learning progress |
| `GET` | `/api/projects/:userId` | Get user projects |
| `POST` | `/api/projects` | Create or assign a project |

---

## 4. Quick Commands

### Initialize Database & Seed Data
```bash
cd backend
npm run init-db
```

### Start Server
```bash
npm run dev
```

### Inspect Tables in MySQL
```bash
mysql -u admin -pRoot@123 learning_roadmap_db -e "SHOW TABLES;"
mysql -u admin -pRoot@123 learning_roadmap_db -e "SELECT id, title, level, progress, is_active FROM roadmaps;"
```

---

## 5. Cloud Hosting Deployment (Railway / Render / VPS)

1. Push `backend/` (`.env` and `node_modules/` are ignored via `.gitignore`).
2. Provision a managed MySQL database (e.g. Railway MySQL or Aiven) and set environment variables on your host:
   * `PORT` (auto-assigned by host)
   * `DATABASE_URL` (or `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `DB_PORT`)
   * `DB_SSL=true` (if your cloud MySQL requires SSL)
   * `AUTH_SECRET=<long-random-secret>`
3. Run `npm run init-db` once against the cloud database to create the 12 tables.
4. Build/run Flutter with your deployed HTTPS URL:
   ```bash
   flutter build apk --dart-define=API_BASE_URL=https://your-app.up.railway.app/api
   ```

