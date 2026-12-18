# Cutebuddie — Skill Roadmap & Career Navigation App

Cutebuddie is an intelligent skill-building and career navigation Flutter application designed to guide learners from novice to mastery with personalized roadmaps, skill assessments, and structured learning preferences.

---

## 🚀 Features Implemented

### 1. Complete Skill Assessment / Quiz System
A robust, 20-question skill evaluation system initiated directly from skill exploration:
- **Seamless Flow**: Explore → Select Skill → Skill Information → Basic Information → Assessment Intro → Quiz → Result.
- **No Bottom Nav Pollution**: Fully integrated into the skill discovery journey without creating a separate quiz tab.
- **Basic Information Questionnaire**: Collects learning goals, daily commitment (30m, 1h, 2h, 3h+), and self-reported experience (which never overrides objective assessment results).
- **Skill-Specific Question Banks**: Tailored 20-question banks for Python, Flutter/Dart, Java, UI/UX Design, Data Science, and extensible category fallbacks.
- **Difficulty Distribution**: 10 Easy (1 pt), 6 Medium (2 pts), 4 Hard (3 pts) = 34 maximum weighted points.
- **Anti-Interruption Lifecycle Protection**: Uses `WidgetsBindingObserver` to detect app backgrounding or switching away during an assessment, immediately invalidating the attempt to maintain testing integrity.
- **AssessmentScoringService**:
  - **Beginner**: Earned score < 50% or significant weakness in easy fundamentals.
  - **Intermediate**: 50–74% with solid performance on medium-level concepts.
  - **Advanced**: 75%+ with demonstrated mastery in medium and hard questions (easy questions alone cannot grant Advanced).
- **Topic Analysis**: Reusable `TopicPerformance` evaluation categorizing skills into *Strong*, *Moderate*, and *Needs Improvement*.
- **Polished Result Screen**:
  - Score percentage and level badge.
  - Difficulty breakdown bars (Easy, Medium, Hard).
  - Strong areas and topics needing improvement.
  - Curated, actionable next steps.
  - Interactive CTAs: View Personalized Roadmap, Learning Resources bottom sheet, and Retake Assessment.
- **Assessment History**: Automatically archives completed assessments with timestamps, score, level, and topic summaries for historical review.

---

### 2. Complete Grouped Settings Section
A professional, unified settings experience embedded inside the existing navigation:
- **Profile**: Displays avatar, username, email, active roadmap, and selected skills with in-place profile and password editing dialogs.
- **Learning**:
  - **My Skills**: View and manage enrolled skills.
  - **Active Roadmap**: Jump straight to the current personalized career roadmap.
  - **Assessment History**: Dedicated screen with detailed performance cards that tap into historical review mode.
  - **Learning Preferences**: Configure daily study commitment (30 min, 1h, 2h, 3+ hours), learning style, and primary goals.
  - **Daily Study Time**: Quick configuration for daily targets.
- **App**:
  - **Notifications**: Independent switches for Learning Reminders, Daily Study Reminders, Roadmap Progress, and Assessment Alerts.
  - **Appearance**: Live theme switching between System Default, Light Theme (Almond Cream & Matcha), and Dark Theme (Deep Forest Eclipse).
  - **Language**: English support with an extensible architecture for future localization.
- **Privacy & Security**:
  - **Privacy**: Transparent on-device local storage disclosures.
  - **Password & Security**: Password updates and session security management.
  - **Account Data**: Overview of stored local records, JSON data export preview, and cache clearing.
- **Support**:
  - **Help & FAQ**: Expandable accordion cards covering common questions on scoring, personalization, and retakes.
  - **Report a Problem**: Categorized problem reporting form with feedback confirmation.
  - **About Cutebuddie**: App branding, version details (v1.0.0+1), mission statement, and cute mascot theme.
- **Account Actions**:
  - **Log Out**: Modal confirmation dialog ("Are you sure you want to log out?") with Cancel and Log Out options, preserving user state on cancel.
  - **Delete Account**: Destructive confirmation dialog with warnings, abstracting data removal.

---

### 3. Proper Roadmap & Course Tracking System
A comprehensive roadmap and course tracking section embedded inside bottom navigation tab 3 and accessible directly from Home and Skill Info:
- **Language / Skill Enrollment**:
  - Allows enrolling in specific languages and roadmaps (e.g., Python, Dart & Flutter, Java, JavaScript, C++, Full Stack, Data Science, UI/UX).
  - Pre-seeded with active enrolled courses and live status tracking.
- **Strictly One-Line Summary (Collapsed State)**:
  - Displays the enrolled language name and progress percentage strictly on a single horizontal row (`[Language Name] ... [Progress %]`).
- **Two-Line Summary & Details (Expanded on Click)**:
  - Tapping or clicking any enrolled language expands the card to display two concise summary lines followed by full curriculum tracking:
    - **Line 1 (Full Progress)**: `Full Progress: X of Y milestones completed (Z%) • In Progress`
    - **Line 2 (Quiz Marks)**: `Quiz Marks: 18/20 (90%) • Level: Advanced • Passed with Distinction` (or `Quiz Marks: Not taken yet • Tap to take diagnostic quiz`).
- **Detailed Milestone Curriculum & Interactive Tracking**:
  - Full breakdown of phases, objectives, estimated study hours, and key topic tags.
  - Interactive "Done" / completion toggle buttons that dynamically recalculate the progress percentage live and update stats across Home and Roadmap tabs.
- **Explore & Catalog Browsing**:
  - Integrated "Explore Catalog" tab with category filtering (Mobile, Web & Full Stack, Systems & Backend, AI & Data) and real-time search to discover and enroll in new languages in one click.

---

## 🎨 Design System & Theme Tokens

- **Almond Cream**: `#D6BD98`
- **Matcha Brew**: `#677D6A`
- **Eclipse Dark**: `#1A241E`
- **Background Light**: `#FAF8F5`
- **Background Dark**: `#121815`
- **Card Background**: `#FFFFFF` / `#1F2922`
- **Border / Divider**: `#E5DFC9` / `#2D3930`
- **AmbientBackground**: Organic floating gradient orbs with soft blur.

---

## 📁 Architecture

The project follows a clean separation of concerns:
```
lib/
├── models/
│   ├── question.dart                # Question model & difficulty enum
│   ├── assessment.dart              # Assessment, UserAnswer, UserBasicInfo
│   ├── assessment_result.dart       # Result, SkillLevel, DifficultyPerformance
│   ├── topic_performance.dart       # Topic analysis & mastery
│   ├── course_roadmap.dart          # RoadmapPhase & EnrolledCourse models
│   ├── learning_preferences.dart    # Daily time, learning style, goals
│   ├── user_profile.dart            # User profile data model
│   └── notification_settings.dart   # Notification preferences
├── repositories/
│   ├── assessment_repository.dart   # 20-question banks & history store
│   └── settings_repository.dart     # Settings, profile & preferences persistence
├── services/
│   ├── assessment_service.dart      # Facade for assessments & history
│   ├── assessment_scoring_service.dart # Weighted scoring, level & topic logic
│   ├── course_tracking_service.dart # Course enrollment, milestones & quiz sync
│   └── settings_service.dart        # Facade & ThemeMode ChangeNotifier
├── screens/
│   ├── assessment/
│   │   ├── skill_info_screen.dart   # Skill overview & assessment/enroll CTA
│   │   ├── basic_info_screen.dart   # User questionnaire
│   │   ├── assessment_intro_screen.dart # Assessment rules & format
│   │   ├── quiz_screen.dart         # 20-question interactive quiz
│   │   └── assessment_result_screen.dart # Result, level, topics & actions
│   ├── roadmap/
│   │   ├── roadmap_screen.dart      # Full course tracker & one-line/two-line UI
│   │   └── roadmap_detail_screen.dart # In-depth milestone view & tracker
│   └── settings/
│       ├── settings_screen.dart     # Grouped settings master page
│       ├── profile_screen.dart      # User profile & edit dialogs
│       ├── assessment_history_screen.dart # Historical assessment cards
│       ├── learning_preferences_screen.dart # Study time & style
│       ├── notification_settings_screen.dart # Toggles & reminders
│       ├── appearance_screen.dart   # Light/Dark/System theme switcher
│       ├── language_screen.dart     # Language selector
│       ├── privacy_screen.dart      # Data & privacy disclosures
│       ├── security_screen.dart     # Security & credentials
│       ├── account_data_screen.dart # Local data overview & cache clear
│       ├── help_screen.dart         # Expandable FAQ cards
│       ├── report_problem_screen.dart # Problem reporting
│       └── about_screen.dart        # Branding & version info
```

---

## 🧪 Testing

A suite of 28 unit and widget tests verifies functionality:
- **Roadmap & Course Tracking**:
  - Course enrollment and state persistence
  - Milestone toggling and real-time progress percentage recalculation
  - Strictly single-line display in collapsed state (`[Language Name] ... [Progress %]`)
  - Two-line display after click/expansion: Line 1 (Full Progress) and Line 2 (Quiz Marks)
  - Diagnostic quiz score updating and level badge synchronization
  - Catalog search and category filtering
- **Assessment**:
  - Question bank loading (10 Easy, 6 Medium, 4 Hard = 20 total)
  - Weighted difficulty scoring (max 34 pts)
  - Level calculation (Beginner, Intermediate, Advanced)
  - Topic performance categorizations
  - History archiving
  - Quiz UI answer selection, disabled Next until selected, and question progression
  - Result screen rendering
- **Settings**:
  - Theme mode notifications and switching (System, Light, Dark)
  - Notification toggles state update
  - Learning preference selections and persistence
  - Profile updates
  - Assessment history list rendering and empty state
  - Expandable FAQ card interaction
  - Logout confirmation modal verification

Run all tests:
```bash
flutter test
```
All 28 tests pass cleanly.
