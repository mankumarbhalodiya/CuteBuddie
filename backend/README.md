# Learning Roadmap Backend (Express + MySQL)

This is the backend REST API server connecting the Flutter Learning Roadmap application to a MySQL database.

## Prerequisites
- Node.js (v18+)
- MySQL Server (Running on port 3306)

## Setup Instructions

### 1. Configure Environment Variables
Open `backend/.env` and update your MySQL credentials:
```env
PORT=5000
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_NAME=learning_roadmap_db
DB_PORT=3306
```

### 2. Initialize Database & Tables
Run the database initialization script to create `learning_roadmap_db` and all tables with default seed data:
```bash
cd backend
npm run init-db
```

### 3. Start the Server
For development with auto-reload:
```bash
npm run dev
```

Or for regular start:
```bash
npm start
```

API will be available at: `http://localhost:5000`
Health check: `http://localhost:5000/api/health`

---

## API Endpoints

### User & Profile
- `GET /api/profile/:userId` - Fetch user profile (username, bio, avatar, selected skills)
- `PUT /api/profile/:userId` - Update user profile & skills
- `GET /api/settings/:userId` - Fetch user learning preferences, notification settings, theme, and language
- `PUT /api/settings/:userId` - Update user settings & preferences

### Roadmaps & Courses
- `GET /api/courses/:userId` - Fetch enrolled courses and milestone progress
- `POST /api/courses/enroll` - Enroll in a course roadmap
- `POST /api/courses/progress` - Update completed milestones for a course
- `POST /api/courses/quiz` - Save quiz score and diagnostic marks

### Assessments
- `GET /api/assessments/:userId` - Fetch user's completed assessments
- `POST /api/assessments/submit` - Save new assessment result
